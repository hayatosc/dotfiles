#!/bin/sh
# set -o pipefail; curl -q -fsSL https://raw.githubusercontent.com/hayatosc/dotfiles/main/scripts/install-agent-cloud.sh | sh
main() (
    set -eu
    die() { printf 'agent-cloud: %s\n' "$*" >&2; exit 1; }
    [ "$#" -eq 0 ] || die 'this installer takes no arguments'
    [ "$(uname -s)" = Linux ] || die 'Linux is required'
    for tool in curl tar sha256sum git mktemp readlink awk; do
        command -v "$tool" >/dev/null 2>&1 || die "required tool missing: $tool"
    done
    case $(uname -m) in
        x86_64) mise_platform=linux-x64 ;;
        aarch64) mise_platform=linux-arm64 ;;
        *) die 'supported architectures: x86_64 and aarch64' ;;
    esac
    codex=${CODEX_HOME:-$HOME/.codex}
    claude=${CLAUDE_CONFIG_DIR:-$HOME/.claude}
    data=${XDG_DATA_HOME:-$HOME/.local/share}/dotfiles-agent-cloud
    agents_skills=$HOME/.agents/skills
    bin=$HOME/.local/bin
    target_agents=${DOTFILES_AGENT:-}
    if [ -z "$target_agents" ]; then
        if [ "${CLAUDE_CODE_REMOTE:-}" = true ] || [ -n "${CLAUDE_CODE_REMOTE_SESSION_ID:-}" ]; then
            target_agents=claude
        elif [ "${CODEX_CLOUD:-}" = true ]; then
            target_agents=codex
        else
            target_agents="claude codex"
        fi
    fi
    case $target_agents in
        all) target_agents="claude codex" ;;
        claude|codex|"claude codex") ;;
        *) die "unrecognized target agent: $target_agents" ;;
    esac
    set -- "$data" "$agents_skills" "$bin"
    case " $target_agents " in *" claude "*) set -- "$@" "$claude/skills" ;; esac
    case " $target_agents " in *" codex "*) set -- "$@" "$codex/hooks" ;; esac
    # Each check walks every ancestor, so this also covers $claude and $codex itself.
    for path in "$@"; do
        case $path in /*) ;; *) die "absolute path required: $path" ;; esac
        while [ "$path" != / ] && [ "${path%/}" != "$path" ]; do path=${path%/}; done
        while [ "$path" != / ]; do
            [ ! -L "$path" ] || die "symlinked destination: $path"
            path=$(dirname "$path")
        done
    done
    # Resolve main once so every source file comes from the same commit.
    ref=${DOTFILES_REF:-}
    if [ -z "$ref" ]; then
        ref=$(GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 \
            git ls-remote https://github.com/hayatosc/dotfiles refs/heads/main) || die 'cannot resolve main'
        ref=${ref%%[!0-9a-f]*}
    fi
    case $ref in *[!0-9a-f]*) die "full commit SHA required: $ref" ;; esac
    [ "${#ref}" -eq 40 ] || die "full commit SHA required: $ref"
    mkdir -p "$data"
    mkdir "$data/lock" 2>/dev/null || die "installation already running: $data/lock"
    work=
    stage=
    cleanup() {
        if [ -n "$stage" ] && [ "$(readlink "$data/current" 2>/dev/null || :)" = "$stage" ]; then stage=; fi
        rm -f -- "$data/lock/current"
        rm -rf -- "$work" "$stage"
        rmdir "$data/lock"
    }
    trap cleanup 0
    trap 'exit 130' INT
    trap 'exit 143' TERM
    work=$(mktemp -d)
    stage=$(mktemp -d "$data/install.XXXXXXXX")
    fetch() { curl -q -fsSL --proto '=https' --proto-redir '=https' "$1" -o "$2" || die "download failed: $1"; }
    fetch "https://codeload.github.com/hayatosc/dotfiles/tar.gz/$ref" "$work/source.tar.gz"
    repo=$work/source
    mkdir "$repo"
    tar -xzf "$work/source.tar.gz" -C "$repo" --strip-components=1
    mise_config=$repo/home/dot_config/mise/config.toml
    mise_lock=$repo/home/dot_config/mise/mise.lock
    # Resolve mise and rtk versions and checksums from the repository's mise config/lock.
    mise_cfg_ver=$(awk '
        /^\[/ { sec = $0; sub(/[[:space:]]*(#.*)?$/, "", sec); next }
        sec == "[tools]" && /^[[:space:]]*"aqua:jdx\/mise"[[:space:]]*=/ {
            val = $0
            sub(/^[[:space:]]*"aqua:jdx\/mise"[[:space:]]*=[[:space:]]*/, "", val)
            if (val ~ /^"/) {
                sub(/^"/, "", val); sub(/".*$/, "", val); print val; exit
            } else if (match(val, /version[[:space:]]*=[[:space:]]*"[^"]*"/)) {
                v = substr(val, RSTART, RLENGTH)
                sub(/^[^"]*"/, "", v); sub(/".*$/, "", v); print v; exit
            }
        }
        sec == "[tools.\"aqua:jdx/mise\"]" && /^[[:space:]]*version[[:space:]]*=/ {
            v = $0; sub(/^[^"]*"/, "", v); sub(/".*$/, "", v); print v; exit
        }
    ' "$mise_config")
    mise_cfg_ver=${mise_cfg_ver#v}
    [ -n "$mise_cfg_ver" ] || die 'missing "aqua:jdx/mise" in mise config'
    mise_lock_ver=$(awk '
        /^\[/ { sec = $0; sub(/[[:space:]]*$/, "", sec); next }
        sec == "[[tools.\"aqua:jdx/mise\"]]" && /^[[:space:]]*version[[:space:]]*=/ {
            v = $0; sub(/^[^"]*"/, "", v); sub(/".*$/, "", v); print v; exit
        }
    ' "$mise_lock")
    mise_lock_ver=${mise_lock_ver#v}
    [ -n "$mise_lock_ver" ] || die 'missing "aqua:jdx/mise" in mise lock'
    [ "$mise_cfg_ver" = "$mise_lock_ver" ] || \
        die "mise version mismatch between config ($mise_cfg_ver) and lock ($mise_lock_ver)"
    mise_lock_field() {
        awk -v target="[tools.\"aqua:jdx/mise\".\"platforms.$mise_platform\"]" -v key="$1" '
            /^\[/ { sec = $0; sub(/[[:space:]]*$/, "", sec); next }
            sec == target && $0 ~ ("^[[:space:]]*" key "[[:space:]]*=") {
                v = $0; sub(/^[^"]*"/, "", v); sub(/".*$/, "", v); print v; exit
            }
        ' "$mise_lock"
    }
    mise_url=$(mise_lock_field url)
    mise_checksum=$(mise_lock_field checksum)
    case $mise_url in
        https://github.com/jdx/mise/releases/download/*/*.tar.gz)
            case $mise_url in *[[:space:]]*) die "unexpected mise download URL: $mise_url" ;; esac ;;
        *) die "unexpected mise download URL: $mise_url" ;;
    esac
    case $mise_checksum in
        sha256:*) mise_checksum=${mise_checksum#sha256:} ;;
        *) die "expected sha256 mise checksum, got: $mise_checksum" ;;
    esac
    case $mise_checksum in *[!0-9a-f]*) die "invalid mise checksum: $mise_checksum" ;; esac
    [ "${#mise_checksum}" -eq 64 ] || die "invalid mise checksum: $mise_checksum"
    fetch "$mise_url" "$work/mise.tar.gz"
    printf '%s  %s\n' "$mise_checksum" "$work/mise.tar.gz" | sha256sum -c -
    tar -xzf "$work/mise.tar.gz" -C "$work"
    rtk_inline=$(awk '
        /^\[/ { s = $0; sub(/[[:space:]]*(#.*)?$/, "", s); in_tools = (s == "[tools]"); next }
        in_tools && /^[[:space:]]*("rtk"|rtk)[[:space:]]*=/ { print }
    ' "$mise_config")
    rtk_tables=$(awk '
        /^\[/ {
            s = $0; sub(/[[:space:]]*(#.*)?$/, "", s)
            p = (s == "[tools.rtk]" || s ~ /^\[tools\.rtk\./ || s == "[tools.\"rtk\"]" || s ~ /^\[tools\."rtk"\./)
        }
        p
    ' "$mise_config")
    [ -n "$rtk_inline$rtk_tables" ] || die 'missing rtk in mise config'
    mkdir -p "$work/home" "$work/project" "$work/linked" "$stage/.agents/skills" "$stage/bin"
    # Only rtk and [skills] declarations and their lock entries are staged; other tools stay out of scope.
    {
        printf '[settings]\nexperimental = true\nlockfile = true\n\n'
        [ -z "$rtk_inline" ] || printf '[tools]\n%s\n\n' "$rtk_inline"
        [ -z "$rtk_tables" ] || printf '%s\n\n' "$rtk_tables"
        awk '
            function flush() {
                if (in_skill && !is_local) printf "%s", buf
                buf = ""; is_local = 0
            }
            /^\[/ {
                flush()
                s = $0; sub(/[[:space:]]*(#.*)?$/, "", s)
                in_skill = (s ~ /^\[skills\./)
            }
            in_skill {
                buf = buf $0 "\n"
                if ($0 ~ /^[[:space:]]*source[[:space:]]*=[[:space:]]*"path:/) is_local = 1
            }
            END { flush() }
        ' "$mise_config"
    } > "$work/project/mise.toml"
    {
        printf 'lockfile_version = 6\n\n'
        awk '
            /^\[/{
                s = $0; sub(/[[:space:]]*$/, "", s)
                p = (s ~ /^\[\[skills\./ || s == "[[tools.rtk]]" || s ~ /^\[tools\.rtk\./ || s == "[[tools.\"rtk\"]]" || s ~ /^\[tools\."rtk"\./)
            }
            p
        ' "$mise_lock"
    } > "$work/project/mise.lock"
    # Forward only set proxy/CA variables; an empty value can disable a default.
    set --
    for var in HTTPS_PROXY HTTP_PROXY NO_PROXY https_proxy http_proxy no_proxy \
        SSL_CERT_FILE SSL_CERT_DIR REQUESTS_CA_BUNDLE CURL_CA_BUNDLE GIT_SSL_CAINFO; do
        eval "value=\${$var-}"
        [ -z "$value" ] || set -- "$@" "$var=$value"
    done
    # A disposable HOME keeps user config and credentials out; locked mode fails on any unpinned entry.
    mise_exec() {
        cmd=$1
        shift
        (cd "$work/project" && env -i PATH="$PATH" HOME="$work/home" "$@" \
            MISE_DATA_DIR="$work/mise-data" MISE_CACHE_DIR="$work/mise-cache" MISE_CONFIG_DIR="$work/mise-config" \
            MISE_YES=1 MISE_LOCKED=1 MISE_TRUSTED_CONFIG_PATHS="$work/project" \
            MISE_DISABLE_UPDATE_WARNING=1 \
            GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL=/dev/null GIT_TERMINAL_PROMPT=0 \
            MISE_BIN="$work/mise/bin/mise" MISE_LINKED="$work/linked" \
            sh -eu -c "$cmd")
    }
    mise_exec '"$MISE_BIN" install && "$MISE_BIN" skills sync --dir "$MISE_LINKED"' "$@"
    rtk_bin=$(mise_exec '"$MISE_BIN" which rtk' "$@")
    [ -f "$rtk_bin" ] && [ -x "$rtk_bin" ] || die "missing rtk binary: $rtk_bin"
    cp "$rtk_bin" "$stage/bin/rtk"
    # Deployed skills are copies: resolve links into mise's data directory, which is discarded.
    for skill in "$work"/linked/*/; do
        [ -f "$skill/SKILL.md" ] || continue
        cp -RL "$skill" "$stage/.agents/skills/"
    done
    for skill in "$repo"/skills/*/SKILL.md; do
        name=$(basename "$(dirname "$skill")")
        [ ! -e "$stage/.agents/skills/$name" ] || die "skill name collision: $name"
        cp -R "$(dirname "$skill")" "$stage/.agents/skills/"
    done
    printf '%s\n' "$ref" > "$stage/SOURCE_REF"
    # Shared preferences without the workstation-only section, plus cloud notes.
    awk '/^## /{skip=($0 == "## Local Environment")} !skip' \
        "$repo/home/dot_agents/AGENTS.md" > "$work/AGENTS.md"
    cat "$repo/cloud/session-notes.md" >> "$work/AGENTS.md"
    # Repository-local hook files wrap the rtk entries shared with the desktop templates.
    for agent in $target_agents; do
        printf '{ "hooks": { "PreToolUse": [ %s ] } }\n' \
            "$(cat "$repo/home/.chezmoitemplates/rtk_hook_$agent.json")" > "$work/hooks.$agent.json"
    done
    # Preflight every name before publishing. Only our exact link is replaceable.
    preflight() {
        for skill in "$stage"/.agents/skills/*; do
            [ -f "$skill/SKILL.md" ] || die "missing SKILL.md: $skill"
            name=${skill##*/}
            dest=$1/$name
            if [ -e "$dest" ] || [ -L "$dest" ]; then
                [ -L "$dest" ] && [ "$(readlink "$dest")" = "$data/current/.agents/skills/$name" ] || die "existing skill: $dest"
            fi
        done
    }
    preflight "$agents_skills"
    case " $target_agents " in *" claude "*) preflight "$claude/skills" ;; esac
    # rtk is optional tooling: an unmanaged rtk at the link path stays as is.
    link_rtk=1
    if [ -e "$bin/rtk" ] || [ -L "$bin/rtk" ]; then
        [ -L "$bin/rtk" ] && [ "$(readlink "$bin/rtk")" = "$data/current/bin/rtk" ] || link_rtk=
    fi
    if [ -e "$data/current" ] || [ -L "$data/current" ]; then
        [ -L "$data/current" ] || die "existing deployment: $data/current"
        case $(readlink "$data/current") in "$data"/install.*) ;; *) die 'unrecognized current deployment' ;; esac
    fi
    set -- "$agents_skills" "$bin"
    case " $target_agents " in *" claude "*) set -- "$@" "$claude/skills" ;; esac
    case " $target_agents " in *" codex "*) set -- "$@" "$codex/hooks" ;; esac
    mkdir -p "$@"
    # Copy seed files only when absent, including dangling user symlinks.
    seed() { [ -e "$2" ] || [ -L "$2" ] || cp "$1" "$2"; }
    case " $target_agents " in
        *" codex "*)
            seed "$work/AGENTS.md" "$codex/AGENTS.md"
            seed "$repo/cloud/codex/config.toml" "$codex/config.toml"
            seed "$repo/home/dot_codex/hooks/executable_rtk-codex.sh" "$codex/hooks/rtk-codex.sh"
            ;;
    esac
    case " $target_agents " in
        *" claude "*)
            seed "$work/AGENTS.md" "$claude/CLAUDE.md"
            ;;
    esac
    seed "$repo/home/dot_agents/private_RTK.md" "$HOME/.agents/RTK.md"
    ln -s "$stage" "$data/lock/current"
    mv -Tf "$data/lock/current" "$data/current"
    live=$stage
    stage= # The published generation must survive cleanup.
    publish() {
        for skill in "$data"/current/.agents/skills/*; do
            name=${skill##*/}
            [ -L "$1/$name" ] || ln -s "$data/current/.agents/skills/$name" "$1/$name"
        done
        for dest in "$1"/*; do
            [ -L "$dest" ] || continue
            name=${dest##*/}
            if [ "$(readlink "$dest")" = "$data/current/.agents/skills/$name" ] && [ ! -e "$dest" ]; then
                rm "$dest"
            fi
        done
    }
    publish "$agents_skills"
    case " $target_agents " in *" claude "*) publish "$claude/skills" ;; esac
    if [ -z "$link_rtk" ]; then
        printf 'agent-cloud: keeping existing %s\n' "$bin/rtk" >&2
    elif [ ! -L "$bin/rtk" ]; then
        ln -s "$data/current/bin/rtk" "$bin/rtk"
    fi
    # Commit as the owner in every repository checked out under the working
    # directory. Repository-local user.* outranks the platform's ~/.gitconfig.
    # Claude Code cloud sessions skip ~/.claude/settings.json, so the rtk hooks
    # go into each repository's local agent settings, excluded from Git.
    git_root=${DOTFILES_GIT_ROOT:-$PWD}
    find "$git_root" -maxdepth 3 -name .git -prune -print |
        while IFS= read -r dotgit; do
            repo_dir=${dotgit%/.git}
            git -C "$repo_dir" config user.name "${DOTFILES_GIT_NAME:-hayatosc}"
            git -C "$repo_dir" config user.email "${DOTFILES_GIT_EMAIL:-145091553+hayatosc@users.noreply.github.com}"
            printf 'agent-cloud: set commit identity in %s\n' "$repo_dir"
            hook_files=
            case " $target_agents " in *" claude "*) hook_files="$hook_files .claude/settings.local.json" ;; esac
            case " $target_agents " in *" codex "*) hook_files="$hook_files .codex/hooks.json" ;; esac
            for hook_file in $hook_files; do
                agent_dir=${hook_file%%/*}
                if [ -L "$repo_dir/$agent_dir" ]; then
                    printf 'agent-cloud: skipping symlinked %s\n' "$repo_dir/$agent_dir" >&2
                    continue
                fi
                if [ -e "$repo_dir/$agent_dir" ] && [ ! -d "$repo_dir/$agent_dir" ]; then
                    printf 'agent-cloud: skipping non-directory %s\n' "$repo_dir/$agent_dir" >&2
                    continue
                fi
                mkdir -p "$repo_dir/$agent_dir"
                seed "$work/hooks$agent_dir.json" "$repo_dir/$hook_file"
                if ! git -C "$repo_dir" check-ignore -q "$hook_file"; then
                    exclude=$(git -C "$repo_dir" rev-parse --path-format=absolute --git-path info/exclude)
                    mkdir -p "$(dirname "$exclude")"
                    printf '/%s\n' "$hook_file" >> "$exclude"
                fi
            done
        done
    # Links resolve through current, so superseded generations are unreferenced.
    for old in "$data"/install.*; do
        [ "$old" = "$live" ] || rm -rf -- "$old"
    done
    printf 'Agent cloud skills installed from %s\n' "$ref"
)
main "$@"
