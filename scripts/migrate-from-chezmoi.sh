#!/usr/bin/env bash
set -euo pipefail

src="${CHEZMOI_SOURCE_DIR:-$HOME/.local/share/chezmoi}"
dst="${DOTFILES_DIR:-$HOME/.dotfiles}"
repo=""
dry_run=0
remove_chezmoi=1

die() {
    printf 'dot-migrate: %s\n' "$*" >&2
    exit 1
}

usage() {
    cat <<'EOF'
Usage: migrate-from-chezmoi.sh [OPTIONS]

Migrate an existing chezmoi checkout to the mise dotfiles layout.

Options:
  -n, --dry-run         Print the planned migration steps without changing anything
      --remove-chezmoi  Remove chezmoi artifacts, empty home/dot_config, and backup after success (default)
      --src <DIR>       Source chezmoi directory (default: $CHEZMOI_SOURCE_DIR or ~/.local/share/chezmoi)
      --dst <DIR>       Target dotfiles directory (default: $DOTFILES_DIR or ~/.dotfiles)
      --repo <URL>      Repository URL for mise bootstrap --from (default: checkout origin)
  -h, --help            Show this help message
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        -n|--dry-run)
            dry_run=1
            shift
            ;;
        --remove-chezmoi)
            remove_chezmoi=1
            shift
            ;;
        --src)
            [ "$#" -ge 2 ] || die "--src requires a directory"
            src="$2"
            shift 2
            ;;
        --dst)
            [ "$#" -ge 2 ] || die "--dst requires a directory"
            dst="$2"
            shift 2
            ;;
        --repo)
            [ "$#" -ge 2 ] || die "--repo requires a URL"
            repo="$2"
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            die "unknown option: $1"
            ;;
    esac
done

src="${src%/}"
dst="${dst%/}"
mise_dir="$HOME/.config/mise"
expected_mise_link="$dst/home/.config/mise"

command -v mise >/dev/null 2>&1 || die "mise is required"

need_move=0
if [ -e "$src" ] && [ -e "$dst" ]; then
    die "both $src and $dst exist; resolve manually before migrating"
elif [ -d "$src" ]; then
    [ -f "$src/home/.config/mise/config.toml" ] || die "expected $src/home/.config/mise/config.toml; pull the latest dotfiles repo first"
    need_move=1
elif [ -d "$dst" ]; then
    [ -f "$dst/home/.config/mise/config.toml" ] || die "expected $dst/home/.config/mise/config.toml"
else
    die "source directory not found: $src"
fi

if [ -z "$repo" ]; then
    repo_dir="$src"
    if [ "$need_move" -eq 0 ]; then
        repo_dir="$dst"
    fi
    repo="$(git -C "$repo_dir" remote get-url origin 2>/dev/null || true)"
    repo="${repo:-https://github.com/hayatosc/dotfiles.git}"
fi

need_backup_mise=0
backup_dir=""
if [ -L "$mise_dir" ]; then
    current_target="$(readlink "$mise_dir")"
    if [ "$current_target" != "$expected_mise_link" ]; then
        need_backup_mise=1
    fi
elif [ -e "$mise_dir" ]; then
    need_backup_mise=1
fi

if [ "$need_backup_mise" -eq 1 ]; then
    backup_dir="$HOME/.config/mise.bak"
    if [ -e "$backup_dir" ] || [ -L "$backup_dir" ]; then
        backup_dir="$HOME/.config/mise.bak.$(date +%Y%m%d%H%M%S)"
    fi
fi

if [ "$dry_run" -eq 1 ]; then
    echo "dot-migrate (dry-run):"
    if [ "$need_move" -eq 1 ]; then
        echo "  mv $src $dst"
    else
        echo "  skip move: $dst already exists"
    fi
    if [ "$need_backup_mise" -eq 1 ]; then
        echo "  mv $mise_dir $backup_dir"
    else
        echo "  skip backup: $mise_dir already points to $expected_mise_link or is absent"
    fi
    echo "  mise bootstrap --from $repo --from-dir $dst --config-dir home/.config/mise --yes --force-dotfiles"
    if [ "$remove_chezmoi" -eq 1 ]; then
        echo "  rm -f $HOME/.local/bin/chezmoi"
        echo "  rm -rf $HOME/.config/chezmoi $HOME/.cache/chezmoi $dst/home/.chezmoidata"
        echo "  find $dst/home/dot_config -depth -type d -empty -delete"
        if [ -n "$backup_dir" ]; then
            echo "  rm -rf $backup_dir"
        fi
    fi
    exit 0
fi

moved_repo=0
backed_up_mise=0
succeeded=0

rollback() {
    set +e
    echo "dot-migrate: migration failed; rolling back changes" >&2
    if [ "$backed_up_mise" -eq 1 ]; then
        rm -rf "$mise_dir"
        mv "$backup_dir" "$mise_dir"
    fi
    if [ "$moved_repo" -eq 1 ]; then
        mv "$dst" "$src"
    fi
}
trap 'if [ "$succeeded" -eq 0 ]; then rollback; fi' EXIT

if [ "$need_move" -eq 1 ]; then
    mkdir -p "$(dirname "$dst")"
    mv "$src" "$dst"
    moved_repo=1
fi

if [ "$need_backup_mise" -eq 1 ]; then
    mkdir -p "$(dirname "$backup_dir")"
    mv "$mise_dir" "$backup_dir"
    backed_up_mise=1
fi

mise bootstrap \
    --from "$repo" \
    --from-dir "$dst" \
    --config-dir home/.config/mise \
    --yes \
    --force-dotfiles

succeeded=1

if [ "$remove_chezmoi" -eq 1 ]; then
    rm -f "$HOME/.local/bin/chezmoi"
    rm -rf "$HOME/.config/chezmoi" "$HOME/.cache/chezmoi" "$dst/home/.chezmoidata"
    if [ -d "$dst/home/dot_config" ]; then
        find "$dst/home/dot_config" -depth -type d -empty -delete
    fi
    if [ -n "$backup_dir" ]; then
        rm -rf "$backup_dir"
    fi
    echo "dot-migrate: removed chezmoi artifacts and migration leftovers"
    if [ -x /snap/bin/chezmoi ]; then
        echo "dot-migrate: snap package 'chezmoi' is still installed; remove with: snap remove chezmoi"
    fi
fi

echo "dot-migrate: complete ($dst -> $mise_dir)"
if [ -n "$backup_dir" ] && [ "$remove_chezmoi" -eq 0 ]; then
    echo "dot-migrate: previous mise config backed up to $backup_dir"
fi
if [ "$remove_chezmoi" -eq 0 ]; then
    echo "dot-migrate: after verifying, you can remove ~/.local/bin/chezmoi, ~/.config/chezmoi, ~/.cache/chezmoi, and $dst/home/.chezmoidata"
fi
