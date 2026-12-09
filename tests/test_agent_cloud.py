"""Exercise the shell entrypoint in disposable homes; no production Python."""
import io
import json
import os
import re
from pathlib import Path
import shutil
import subprocess
import tarfile
import tempfile
import tomllib
import unittest

ROOT = Path(__file__).resolve().parents[1]
REAL_GIT = shutil.which("git")
SCRIPT = ROOT / "scripts/install-agent-cloud.sh"
REF = "0123456789abcdef0123456789abcdef01234567"
MISE_FIXTURE_VER = "2099.1.2"
MISE_X64_URL = (
    f"https://github.com/jdx/mise/releases/download/v{MISE_FIXTURE_VER}/"
    f"mise-v{MISE_FIXTURE_VER}-linux-x64-musl.tar.gz"
)
MISE_ARM64_URL = (
    f"https://github.com/jdx/mise/releases/download/v{MISE_FIXTURE_VER}/"
    f"mise-v{MISE_FIXTURE_VER}-linux-arm64-musl.tar.gz"
)
MISE_X64_HEX = "1" * 64
MISE_ARM64_HEX = "2" * 64


class InstallerTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.home = self.root / "home with spaces"
        self.home.mkdir()
        self.bin = self.root / "bin"
        self.bin.mkdir()
        self.data = self.home / ".local/share/dotfiles-agent-cloud"
        self.skills = self.home / ".agents/skills"
        self.codex = self.home / ".codex"
        self.claude = self.home / ".claude"
        self.env = dict(os.environ, HOME=str(self.home), PATH=f"{self.bin}:{os.environ['PATH']}")
        for key in ("CODEX_HOME", "CLAUDE_CONFIG_DIR", "XDG_DATA_HOME", "XDG_STATE_HOME",
                    "DOTFILES_REF", "REQUESTS_CA_BUNDLE"):
            self.env.pop(key, None)
        self.source_files = {
            "home/dot_config/mise/config.toml": (
                '[tools]\n'
                'bat = "1"\n'
                f'"aqua:jdx/mise" = "{MISE_FIXTURE_VER}"\n'
                'rtk = "v0.99.0"\n\n'
                '[skills.yomiyasu]\n'
                'source = "github:o/r"\n\n'
                '[skills.local]\n'
                'source = "path:~/.local/share/chezmoi/skills/local"\n\n'
                '[env]\n'
                'A = "1"\n'
            ),
            "home/dot_config/mise/mise.lock": (
                'lockfile_version = 6\n\n'
                '[[skills.yomiyasu]]\n'
                'commit = "abc"\n\n'
                '[[tools."aqua:jdx/mise"]]\n'
                f'version = "{MISE_FIXTURE_VER}"\n'
                'backend = "aqua:jdx/mise"\n'
                f'specifiers = ["{MISE_FIXTURE_VER}"]\n\n'
                '[tools."aqua:jdx/mise"."platforms.linux-x64"]\n'
                f'checksum = "sha256:{MISE_X64_HEX}"\n'
                f'url = "{MISE_X64_URL}"\n\n'
                '[tools."aqua:jdx/mise"."platforms.linux-arm64"]\n'
                f'checksum = "sha256:{MISE_ARM64_HEX}"\n'
                f'url = "{MISE_ARM64_URL}"\n\n'
                '[[tools.bat]]\n'
                'version = "1"\n\n'
                '[[tools.rtk]]\n'
                'version = "v0.99.0"\n'
                '[tools.rtk."platforms.linux-x64"]\n'
                'url = "https://example.com/rtk.tar.gz"\n'
            ),
            "skills/local/SKILL.md": "local skill\n",
            "home/dot_agents/AGENTS.md": "# Prefs\n\nshared\n\n## Local Environment\n\n- alias\n",
            "cloud/session-notes.md": "## Cloud Session\n",
            "cloud/codex/config.toml": "model_reasoning_effort = 'high'\n",
            "home/.chezmoitemplates/rtk_hook_claude.json": '{"matcher": "Bash"}\n',
            "home/.chezmoitemplates/rtk_hook_codex.json": '{"matcher": "exec"}\n',
            "home/dot_codex/hooks/executable_rtk-codex.sh": "rtk codex fixture\n",
            "home/dot_agents/private_RTK.md": "rtk notes\n",
        }
        self.bundle_source()
        self.mise = '''#!/bin/sh
set -eu
[ "$MISE_LOCKED" = 1 ]
[ -z "${GITHUB_TOKEN:-}" ]
grep -q '^\\[skills\\.yomiyasu\\]$' mise.toml
grep -q '^rtk = ' mise.toml
grep -q '^\\[\\[skills\\.yomiyasu\\]\\]$' mise.lock
grep -q '^\\[\\[tools\\.rtk\\]\\]$' mise.lock
! grep -q 'bat' mise.toml
! grep -q 'bat' mise.lock
! grep -q 'aqua:jdx/mise' mise.toml
! grep -q 'aqua:jdx/mise' mise.lock
case "$*" in
install)
    printf '%s' "${REQUESTS_CA_BUNDLE-unset}" > '@ROOT@/ca'
    mkdir -p "$MISE_DATA_DIR/rtk"
    printf '#!/bin/sh\\necho rtk fixture\\n' > "$MISE_DATA_DIR/rtk/rtk"
    chmod 755 "$MISE_DATA_DIR/rtk/rtk" ;;
"skills sync --dir "*)
    mkdir -p "$4/yomiyasu" "$MISE_DATA_DIR/skills"
    printf 'external skill\\n' > "$MISE_DATA_DIR/skills/SKILL.md"
    ln -s "$MISE_DATA_DIR/skills/SKILL.md" "$4/yomiyasu/SKILL.md" ;;
"which rtk")
    printf '%s\\n' "$MISE_DATA_DIR/rtk/rtk" ;;
*) exit 2 ;;
esac
'''
        self.bundle_mise()
        self.command("git", f"""if [ "$*" = 'ls-remote https://github.com/hayatosc/dotfiles refs/heads/main' ]; then
printf '%s\\trefs/heads/main\\n' {REF}
else
exec '{REAL_GIT}' "$@"
fi
""")
        # The installer configures repositories under its working directory.
        self.cwd = self.root / "work"
        self.cwd.mkdir()
        expected_mise_url = MISE_ARM64_URL if os.uname().machine == "aarch64" else MISE_X64_URL
        expected_mise_hex = MISE_ARM64_HEX if os.uname().machine == "aarch64" else MISE_X64_HEX
        self.command("curl", f'''src=
for arg do
case "$arg" in
https://codeload.github.com/hayatosc/dotfiles/tar.gz/{REF}) src='{self.root}/source.tar.gz';;
{expected_mise_url}) src='{self.root}/mise.tar.gz';;
esac
done
[ -n "$src" ] || exit 22
for last do :; done
cp "$src" "$last"
''')
        # Real checksum verification is exercised by the integration run; still assert the resolved digest matches mise.lock.
        self.command("sha256sum", f'''read -r line
[ "${{line%% *}}" = "{expected_mise_hex}" ]
''')

    def command(self, name, body):
        path = self.bin / name
        path.write_text("#!/bin/sh\nset -eu\n" + body)
        path.chmod(0o755)

    def bundle_source(self):
        with tarfile.open(self.root / "source.tar.gz", "w:gz") as tar:
            for name, value in self.source_files.items():
                info = tarfile.TarInfo(f"hayatosc-dotfiles-{REF[:7]}/{name}")
                data = value.encode()
                info.size = len(data)
                tar.addfile(info, io.BytesIO(data))

    def bundle_mise(self):
        body = self.mise.replace("@ROOT@", str(self.root)).encode()
        with tarfile.open(self.root / "mise.tar.gz", "w:gz") as tar:
            info = tarfile.TarInfo("mise/bin/mise")
            info.mode = 0o755
            info.size = len(body)
            tar.addfile(info, io.BytesIO(body))

    def run_install(self, success=True):
        result = subprocess.run(["sh"], input=SCRIPT.read_text(), text=True,
                                env=self.env, capture_output=True, cwd=self.cwd)
        self.assertEqual(result.returncode == 0, success, result.stdout + result.stderr)
        self.assertFalse((self.data / "lock").exists())
        return result

    def test_install_rerun_preserves_user_files(self):
        self.codex.mkdir()
        (self.codex / "config.toml").write_text("user config")
        (self.codex / "AGENTS.md").symlink_to("absent-user-file")
        self.skills.mkdir(parents=True)
        (self.skills / "unrelated").mkdir()
        self.env["GITHUB_TOKEN"] = "test-token-never-inherited"
        self.run_install()
        self.assertEqual((self.root / "ca").read_text(), "unset")
        self.run_install()
        self.assertEqual((self.skills / "local/SKILL.md").read_text(), "local skill\n")
        self.assertEqual((self.skills / "yomiyasu/SKILL.md").read_text(), "external skill\n")
        self.assertEqual((self.codex / "config.toml").read_text(), "user config")
        self.assertEqual(os.readlink(self.codex / "AGENTS.md"), "absent-user-file")
        self.assertTrue((self.skills / "unrelated").is_dir())

    def test_seeds_absent_config(self):
        self.run_install()
        instructions = "# Prefs\n\nshared\n\n## Cloud Session\n"
        self.assertEqual((self.codex / "AGENTS.md").read_text(), instructions)
        self.assertEqual((self.claude / "CLAUDE.md").read_text(), instructions)
        self.assertTrue((self.codex / "config.toml").is_file())
        self.assertEqual((self.codex / "hooks/rtk-codex.sh").read_text(), "rtk codex fixture\n")
        self.assertEqual((self.home / ".agents/RTK.md").read_text(), "rtk notes\n")
        # Cloud sessions do not read user settings.json, so none is seeded.
        self.assertFalse((self.claude / "settings.json").exists())

    def test_claude_code_skills_and_user_files(self):
        (self.claude / "skills/platform").mkdir(parents=True)
        (self.claude / "settings.json").write_text("user settings")
        self.run_install()
        self.assertEqual((self.claude / "skills/local/SKILL.md").read_text(), "local skill\n")
        self.assertEqual(os.readlink(self.claude / "skills/local"),
                         str(self.data / "current/.agents/skills/local"))
        self.assertTrue((self.claude / "skills/platform").is_dir())
        self.assertEqual((self.claude / "settings.json").read_text(), "user settings")

    def test_claude_collision_blocks_both_destinations(self):
        (self.claude / "skills/local").mkdir(parents=True)
        self.run_install(False)
        self.assertFalse(self.skills.exists())
        self.assertFalse((self.data / "current").exists())

    def test_rerun_prunes_generations_and_caches(self):
        self.run_install()
        self.run_install()
        generations = list(self.data.glob("install.*"))
        self.assertEqual(generations, [Path(os.readlink(self.data / "current"))])
        self.assertEqual(sorted(p.name for p in generations[0].iterdir()),
                         [".agents", "SOURCE_REF", "bin"])
        self.assertEqual((generations[0] / "SOURCE_REF").read_text(), REF + "\n")

    def test_rtk_link_follows_current(self):
        rtk = self.home / ".local/bin/rtk"
        self.run_install()
        self.run_install()
        self.assertEqual(os.readlink(rtk), str(self.data / "current/bin/rtk"))
        result = subprocess.run([str(rtk)], capture_output=True, text=True, check=True)
        self.assertEqual(result.stdout, "rtk fixture\n")

    def test_unmanaged_rtk_is_kept(self):
        rtk = self.home / ".local/bin/rtk"
        rtk.parent.mkdir(parents=True)
        rtk.write_text("user rtk")
        result = self.run_install()
        self.assertIn("keeping existing", result.stderr)
        self.assertEqual(rtk.read_text(), "user rtk")
        self.assertTrue((self.skills / "local/SKILL.md").is_file())

    def git_identity(self, repo):
        return [subprocess.run([REAL_GIT, "-C", str(repo), "config", "--local", key],
                               capture_output=True, text=True).stdout.strip()
                for key in ("user.name", "user.email")]

    def test_sets_identity_in_each_repository(self):
        repos = [self.cwd, self.cwd / "a", self.cwd / "group/b"]
        for repo in repos:
            repo.mkdir(parents=True, exist_ok=True)
            subprocess.run([REAL_GIT, "init", "-q", str(repo)], check=True)
        (self.cwd / "plain").mkdir()
        result = self.run_install()
        for repo in repos:
            self.assertEqual(self.git_identity(repo), ["hayatosc", "145091553+hayatosc@users.noreply.github.com"])
            self.assertIn(f"set commit identity in {repo}", result.stdout)
            for path, matcher in ((".claude/settings.local.json", "Bash"), (".codex/hooks.json", "exec")):
                hooks = json.loads((repo / path).read_text())
                self.assertEqual(hooks, {"hooks": {"PreToolUse": [{"matcher": matcher}]}})
        self.assertFalse((self.cwd / "plain/.git").exists())
        self.assertFalse((self.cwd / "plain/.claude").exists())
        # The nested repositories are untracked from the outer one, so check each alone.
        status = subprocess.run([REAL_GIT, "-C", str(self.cwd / "a"), "status", "--porcelain"],
                                capture_output=True, text=True, check=True)
        self.assertEqual(status.stdout, "")

    def test_rerun_keeps_hook_files_and_single_exclude(self):
        repo = self.cwd
        subprocess.run([REAL_GIT, "init", "-q", str(repo)], check=True)
        (repo / ".claude").mkdir()
        (repo / ".claude/settings.local.json").write_text("user settings")
        self.run_install()
        self.run_install()
        self.assertEqual((repo / ".claude/settings.local.json").read_text(), "user settings")
        exclude = (repo / ".git/info/exclude").read_text().splitlines()
        self.assertEqual(exclude.count("/.claude/settings.local.json"), 1)
        self.assertEqual(exclude.count("/.codex/hooks.json"), 1)

    def test_symlinked_claude_dir_is_skipped(self):
        subprocess.run([REAL_GIT, "init", "-q", str(self.cwd)], check=True)
        elsewhere = self.root / "elsewhere"
        elsewhere.mkdir()
        (self.cwd / ".claude").symlink_to(elsewhere)
        result = self.run_install()
        self.assertIn("skipping symlinked", result.stderr)
        self.assertEqual(list(elsewhere.iterdir()), [])
        self.assertEqual(self.git_identity(self.cwd)[0], "hayatosc")
        self.assertTrue((self.cwd / ".codex/hooks.json").is_file())

    def test_file_agent_dir_is_skipped(self):
        subprocess.run([REAL_GIT, "init", "-q", str(self.cwd)], check=True)
        (self.cwd / ".codex").write_text("")
        result = self.run_install()
        self.assertIn("skipping non-directory", result.stderr)
        self.assertEqual(self.git_identity(self.cwd)[0], "hayatosc")
        self.assertTrue((self.cwd / ".claude/settings.local.json").is_file())
        self.assertFalse((self.cwd / ".codex/hooks.json").exists())

    def test_claude_cloud_scopes_to_claude_only(self):
        subprocess.run([REAL_GIT, "init", "-q", str(self.cwd)], check=True)
        # Even with an obstructing .codex file, Claude cloud skips codex entirely.
        (self.cwd / ".codex").write_text("")
        self.env.update(CLAUDE_CODE_REMOTE="true")
        result = self.run_install()
        self.assertNotIn("skipping non-directory", result.stderr)
        self.assertTrue((self.claude / "CLAUDE.md").is_file())
        self.assertTrue((self.claude / "skills").is_dir())
        self.assertTrue((self.cwd / ".claude/settings.local.json").is_file())
        self.assertFalse((self.codex / "AGENTS.md").exists())
        self.assertFalse((self.codex / "config.toml").exists())
        self.assertFalse((self.codex / "hooks").exists())
        self.assertFalse((self.cwd / ".codex/hooks.json").exists())

    def test_agent_override_scopes_target_agent(self):
        subprocess.run([REAL_GIT, "init", "-q", str(self.cwd)], check=True)
        self.env.update(DOTFILES_AGENT="codex")
        self.run_install()
        self.assertTrue((self.codex / "AGENTS.md").is_file())
        self.assertTrue((self.cwd / ".codex/hooks.json").is_file())
        self.assertFalse((self.claude / "CLAUDE.md").exists())
        self.assertFalse((self.claude / "skills").exists())
        self.assertFalse((self.cwd / ".claude/settings.local.json").exists())

    def test_desktop_templates_include_shared_rtk_hooks(self):
        # The cloud hook files are built from the fragments the desktop configs render.
        for template, fragment in (("home/dot_claude/private_settings.json.tmpl", "rtk_hook_claude.json"),
                                   ("home/dot_codex/hooks.json.tmpl", "rtk_hook_codex.json")):
            self.assertIn(f'{{{{ template "{fragment}" . }}}}', (ROOT / template).read_text())
            json.loads((ROOT / "home/.chezmoitemplates" / fragment).read_text())

    def test_identity_override_and_root(self):
        repo = self.root / "elsewhere"
        subprocess.run([REAL_GIT, "init", "-q", str(repo)], check=True)
        self.env.update(DOTFILES_GIT_ROOT=str(repo), DOTFILES_GIT_NAME="Some One",
                        DOTFILES_GIT_EMAIL="one@example.com")
        self.run_install()
        self.assertEqual(self.git_identity(repo), ["Some One", "one@example.com"])

    def test_explicit_ref_and_ca_forwarding(self):
        self.command("git", "exit 1\n")
        self.env.update(DOTFILES_REF=REF, REQUESTS_CA_BUNDLE="/ca bundle.crt")
        self.run_install()
        self.assertEqual((self.root / "ca").read_text(), "/ca bundle.crt")
        for ref in ("main", REF[:7], REF.upper()):
            with self.subTest(ref=ref):
                self.env["DOTFILES_REF"] = ref
                self.assertIn("full commit SHA", self.run_install(False).stderr)

    def test_unresolved_main_fails_before_changes(self):
        self.command("git", "exit 128\n")
        self.assertIn("cannot resolve main", self.run_install(False).stderr)
        self.assertFalse(self.data.exists())

    def test_repository_instructions_keep_stripped_section(self):
        # The installer drops this workstation-only section by its exact heading.
        text = (ROOT / "home/dot_agents/AGENTS.md").read_text()
        self.assertIn("\n## Local Environment\n", text)

    def test_collision_leaves_existing_deployment(self):
        self.skills.mkdir(parents=True)
        (self.skills / "local").mkdir()
        self.run_install(False)
        self.assertFalse((self.data / "current").exists())
        self.assertFalse(self.codex.exists())
        self.assertFalse(self.claude.exists())
        self.assertTrue((self.skills / "local").is_dir())

    def test_failed_mise_preserves_previous_install(self):
        self.run_install()
        current = os.readlink(self.data / "current")
        self.mise = "#!/bin/sh\nexit 23\n"
        self.bundle_mise()
        self.run_install(False)
        self.assertEqual(os.readlink(self.data / "current"), current)
        self.assertEqual((self.skills / "local/SKILL.md").read_text(), "local skill\n")
        self.assertEqual(len(list(self.data.glob("install.*"))), 1)

    def interrupted_publication(self, tool):
        self.run_install()
        previous = os.readlink(self.data / "current")
        self.command(tool, f'''/usr/bin/{tool} "$@"
case "$*" in
*'/lock/current'*) kill -TERM "$PPID" ;;
esac
''')
        result = self.run_install(False)
        self.assertEqual(result.returncode, 143)
        (self.bin / tool).unlink()
        current = os.readlink(self.data / "current")
        if tool == "ln":
            self.assertEqual(current, previous)
        else:
            self.assertNotEqual(current, previous)
        self.assertTrue(Path(current).is_dir())
        self.assertEqual((self.skills / "local/SKILL.md").read_text(), "local skill\n")
        self.run_install()

    def test_signal_before_publish_removes_temporary_link(self):
        self.interrupted_publication("ln")

    def test_signal_after_publish_preserves_live_generation(self):
        self.interrupted_publication("mv")

    def test_download_and_checksum_failures(self):
        for tool in ("curl", "sha256sum"):
            with self.subTest(tool=tool):
                saved = (self.bin / tool).read_text()
                self.command(tool, "exit 22\n")
                self.run_install(False)
                self.assertFalse(self.skills.exists())
                (self.bin / tool).write_text(saved)

    def test_custom_codex_home_and_retired_link(self):
        custom = self.root / "custom codex"
        self.env["CODEX_HOME"] = str(custom)
        self.run_install()
        retired = self.skills / "retired"
        retired.symlink_to(self.data / "current/.agents/skills/retired")
        self.run_install()
        self.assertFalse(retired.is_symlink())
        self.assertTrue((custom / "AGENTS.md").is_file())
        self.assertFalse(self.codex.exists())

    def test_replaced_managed_skill_blocks_update(self):
        self.run_install()
        current = os.readlink(self.data / "current")
        (self.skills / "local").unlink()
        (self.skills / "local").mkdir()
        self.run_install(False)
        self.assertEqual(os.readlink(self.data / "current"), current)
        self.assertTrue((self.skills / "local").is_dir())

    def test_trailing_slash_codex_symlink_rejected(self):
        elsewhere = self.root / "elsewhere"
        elsewhere.mkdir()
        self.codex.symlink_to(elsewhere)
        self.env["CODEX_HOME"] = str(self.codex) + "///"
        self.run_install(False)
        self.assertEqual(list(elsewhere.iterdir()), [])

    def test_claude_skills_symlink_rejected(self):
        elsewhere = self.root / "elsewhere"
        elsewhere.mkdir()
        self.claude.mkdir()
        (self.claude / "skills").symlink_to(elsewhere)
        self.assertIn("symlinked destination", self.run_install(False).stderr)
        self.assertEqual(list(elsewhere.iterdir()), [])

    def test_destination_symlink_rejected(self):
        elsewhere = self.root / "elsewhere"
        elsewhere.mkdir()
        (self.home / ".agents").symlink_to(elsewhere)
        self.run_install(False)
        self.assertEqual(list(elsewhere.iterdir()), [])

    def test_mismatched_mise_lock_version_is_rejected(self):
        self.source_files["home/dot_config/mise/mise.lock"] = self.source_files[
            "home/dot_config/mise/mise.lock"
        ].replace(f'version = "{MISE_FIXTURE_VER}"', 'version = "2099.9.9"', 1)
        self.bundle_source()
        result = self.run_install(False)
        self.assertIn("mise version mismatch", result.stderr)
        self.assertFalse((self.data / "current").exists())

    def test_missing_rtk_in_config_is_rejected(self):
        self.source_files["home/dot_config/mise/config.toml"] = self.source_files[
            "home/dot_config/mise/config.toml"
        ].replace('rtk = "v0.99.0"\n', "", 1)
        self.bundle_source()
        result = self.run_install(False)
        self.assertIn("missing rtk in mise config", result.stderr)
        self.assertFalse((self.data / "current").exists())

    def test_invalid_mise_url_or_checksum_is_rejected(self):
        url_target = MISE_ARM64_URL if os.uname().machine == "aarch64" else MISE_X64_URL
        hex_target = MISE_ARM64_HEX if os.uname().machine == "aarch64" else MISE_X64_HEX
        base_lock = self.source_files["home/dot_config/mise/mise.lock"]
        cases = [
            (url_target, "https://evil.example.com/mise.tar.gz", "unexpected mise download URL"),
            (url_target, url_target.removesuffix(".tar.gz") + ".tar.zst", "unexpected mise download URL"),
            (f"sha256:{hex_target}", "sha512:abc", "expected sha256 mise checksum"),
            (f"sha256:{hex_target}", "sha256:bad", "invalid mise checksum"),
        ]
        for old, new, message in cases:
            with self.subTest(new=new):
                self.source_files["home/dot_config/mise/mise.lock"] = base_lock.replace(old, new)
                self.bundle_source()
                result = self.run_install(False)
                self.assertIn(message, result.stderr)
                self.assertFalse((self.data / "current").exists())

    def test_no_hardcoded_versions_in_cloud_installer_or_workflows(self):
        installer = SCRIPT.read_text()
        self.assertIsNone(re.search(r"https://github\.com/jdx/mise/releases/download/v?\d", installer))
        self.assertNotIn("https://github.com/rtk-ai/rtk/releases/download/", installer)
        self.assertIsNone(re.search(r"\b[0-9a-f]{64}\b", installer))
        self.assertIsNone(re.search(r"\bv?20\d{2}\.\d+\.\d+\b", installer))
        self.assertIsNone(re.search(r"\bv?0\.52\.0\b", installer))
        for wf in (".github/workflows/mise-lock.yml", ".github/workflows/mise-check.yml"):
            text = (ROOT / wf).read_text()
            self.assertIsNone(re.search(r"(?m)^\s*version:\s*[\"']?20\d{2}\.", text), wf)
        cloud_wf = (ROOT / ".github/workflows/agent-cloud.yml").read_text()
        self.assertNotIn("rtk 0.", cloud_wf)

    def test_repo_mise_config_and_lock_provide_cloud_tools(self):
        with (ROOT / "home/dot_config/mise/config.toml").open("rb") as f:
            config = tomllib.load(f)
        with (ROOT / "home/dot_config/mise/mise.lock").open("rb") as f:
            lock = tomllib.load(f)

        self.assertEqual(lock.get("lockfile_version"), 6)
        tools_cfg = config["tools"]
        tools_lock = lock["tools"]

        mise_req = tools_cfg["aqua:jdx/mise"]
        mise_ver = (mise_req["version"] if isinstance(mise_req, dict) else mise_req).lstrip("v")
        mise_entry = tools_lock["aqua:jdx/mise"][0]
        self.assertEqual(mise_entry["version"].lstrip("v"), mise_ver)
        for plat in ("platforms.linux-x64", "platforms.linux-arm64"):
            info = mise_entry[plat]
            self.assertRegex(info["url"], r"^https://github\.com/jdx/mise/releases/download/.+\.tar\.gz$")
            self.assertRegex(info["checksum"], r"^sha256:[0-9a-f]{64}$")

        rtk_req = tools_cfg["rtk"]
        rtk_ver = (rtk_req["version"] if isinstance(rtk_req, dict) else rtk_req).lstrip("v")
        rtk_entry = tools_lock["rtk"][0]
        self.assertEqual(rtk_entry["version"].lstrip("v"), rtk_ver)
        for plat in ("platforms.linux-x64", "platforms.linux-arm64"):
            info = rtk_entry[plat]
            self.assertTrue(info["url"].startswith("https://"))
            self.assertRegex(info["checksum"], r"^sha256:[0-9a-f]{64}$")

        skills_cfg = config["skills"]
        skills_lock = lock["skills"]
        local_skills_cfg = {
            name: spec for name, spec in skills_cfg.items()
            if isinstance(spec, dict) and str(spec.get("source", "")).startswith("path:")
        }
        external_skills_cfg = {
            name: spec for name, spec in skills_cfg.items()
            if name not in local_skills_cfg
        }
        repo_local_skills = {p.parent.name for p in (ROOT / "skills").glob("*/SKILL.md")}
        self.assertEqual(set(local_skills_cfg), repo_local_skills)
        for name, spec in local_skills_cfg.items():
            self.assertEqual(spec, {"source": f"path:~/.local/share/chezmoi/skills/{name}"})
        self.assertEqual(set(external_skills_cfg), set(skills_lock))
        for name, spec in external_skills_cfg.items():
            locked = skills_lock[name][0]
            self.assertRegex(locked["commit"], r"^[0-9a-f]{40}$")
            self.assertRegex(locked["checksum"], r"^blake3:[0-9a-f]{64}$")
            if "ref" in spec and re.fullmatch(r"[0-9a-f]{40}", spec["ref"]):
                self.assertEqual(locked["commit"], spec["ref"])


if __name__ == "__main__":
    unittest.main()
