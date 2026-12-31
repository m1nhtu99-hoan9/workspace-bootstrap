#!/usr/bin/env python3
"""Run dotfiles-sync.py in a temporary home folder and repository.

Run: python3 -I tools/tests/test_dotfiles_sync.py   (standard library only)
"""
import os, shutil, subprocess, sys, tempfile, unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent.parent / "dotfiles-sync.py"
TOKEN = "gh" + "p_" + "notarealtoken" * 2  # in parts, so that a secret scanner does not stop on this file

class TestDotfilesSync(unittest.TestCase):
    def setUp(self):
        scratch = tempfile.TemporaryDirectory()
        self.addCleanup(scratch.cleanup)
        self.home, self.root = Path(scratch.name, "home"), Path(scratch.name, "repo")
        self.env = {"PATH": os.environ["PATH"], "HOME": str(self.home), "GIT_CONFIG_GLOBAL": os.devnull, "GIT_CONFIG_NOSYSTEM": "1",
                    "PYTHONDONTWRITEBYTECODE": "1"}  # Apple's Python keeps its cache in the home folder
        for role in ("AUTHOR", "COMMITTER"):
            self.env.update({f"GIT_{role}_NAME": "Test", f"GIT_{role}_EMAIL": "test@example.invalid"})
        self.nvim, self.zsh = self.home / ".config/nvim", self.home / ".zshrc"
        self.repo_nvim, self.repo_zsh = self.root / "dotfiles/nvim", self.root / "dotfiles/zsh/.zshrc"
        for path, text in [(self.nvim / "init.lua", "one\n"), (self.nvim / "lua/old.lua", "old\n"), (self.zsh, "alias a=b\n")]:
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        (self.root / "tools").mkdir(parents=True)
        shutil.copy(SCRIPT, self.root / "tools")
        shutil.copytree(self.nvim, self.repo_nvim)
        self.repo_zsh.parent.mkdir()
        shutil.copy(self.zsh, self.repo_zsh)
        self.git("init", "--quiet", "--template=")
        self.commit()

    def git(self, *args):
        subprocess.run(["git", "-C", str(self.root), *args], check=True, capture_output=True, env=self.env)

    def commit(self):
        self.git("add", ".")
        self.git("commit", "--quiet", "-m", "x")

    def sync(self, *args):
        return subprocess.run([sys.executable, str(self.root / "tools/dotfiles-sync.py"), *args], capture_output=True, text=True, env=self.env)

    def refuses(self, *args, names):
        before = [p.read_bytes() for p in sorted(self.root.parent.rglob("*")) if p.is_file() and ".git" not in p.parts]
        result = self.sync(*args)
        self.assertNotEqual(result.returncode, 0)
        self.assertIn(names, result.stderr)
        self.assertEqual([p.read_bytes() for p in sorted(self.root.parent.rglob("*")) if p.is_file() and ".git" not in p.parts], before)

    def test_status_names_what_differs(self):
        self.zsh.write_text("alias a=c\n")
        result = self.sync()
        self.assertIn(".zshrc", result.stdout)
        self.assertNotIn("init.lua", result.stdout)
        self.assertEqual(result.returncode, 1)

    def test_status_names_a_config_that_one_side_does_not_have(self):
        self.zsh.unlink()
        result = self.sync()
        self.assertEqual((result.returncode, result.stdout, result.stderr), (1, "zsh: only in the repository\n", ""))

    def test_status_tells_a_failed_comparison_from_a_difference(self):
        broken = self.home / "bin/diff"  # an unreadable file would not stop root
        broken.parent.mkdir()
        broken.write_text("#!/bin/sh\nexit 2\n")
        broken.chmod(0o755)
        self.env["PATH"] = f"{broken.parent}:{self.env['PATH']}"
        self.assertEqual(self.sync().returncode, 2)

    def test_a_folder_in_place_of_a_file_stops_every_copy(self):
        (self.nvim / "init.lua").write_text("two\n")
        for path, command in ((self.zsh, "push"), (self.zsh, "pull"), (self.repo_zsh, "push")):
            with self.subTest(f"{command} {path.parent.name}"):
                path.unlink()
                path.mkdir()
                self.refuses(command, "nvim", "zsh", names="must be a file")
                path.rmdir()
                path.write_text("alias a=b\n")

    def test_one_refusal_stops_every_copy(self):
        (self.nvim / "init.lua").write_text("two\n")
        self.zsh.write_text(f"x {TOKEN}\n")
        self.refuses("pull", "nvim", "zsh", names=".zshrc:1")
        self.refuses("push", "nvim", "herdr", names="herdr")

    def test_two_pushes_in_a_row_keep_two_backups(self):
        for _ in range(2):
            self.assertEqual(self.sync("push", "zsh", "zsh").returncode, 0)
        self.assertEqual(len(list((self.home / ".local/state/dotfiles-backup").iterdir())), 2)

    def test_pull_copies_edits_new_files_and_deletes(self):
        (self.nvim / "init.lua").write_text("two\n")
        (self.nvim / "new.lua").write_text("new\n")
        (self.nvim / "lua/old.lua").unlink()
        self.assertEqual(self.sync("pull", "nvim").returncode, 0)
        self.assertEqual((self.repo_nvim / "init.lua").read_text(), "two\n")
        self.assertTrue((self.repo_nvim / "new.lua").exists())
        self.assertFalse((self.repo_nvim / "lua/old.lua").exists())

    def test_push_copies_deletes_and_keeps_a_backup(self):
        (self.repo_nvim / "init.lua").write_text("two\n")
        (self.repo_nvim / "lua/old.lua").unlink()
        self.commit()
        (self.nvim / "mine.lua").write_text("mine\n")
        self.assertEqual(self.sync("push", "nvim").returncode, 0)
        self.assertEqual(sorted(p.name for p in self.nvim.rglob("*.lua")), ["init.lua"])
        self.assertEqual((self.nvim / "init.lua").read_text(), "two\n")
        saved = {p.name: p.read_text() for p in (self.home / ".local/state/dotfiles-backup").rglob("*.lua")}
        self.assertEqual(saved, {"init.lua": "one\n", "old.lua": "old\n", "mine.lua": "mine\n"})
        self.assertEqual(self.zsh.read_text(), "alias a=b\n")

    def test_push_sets_up_a_new_machine(self):
        shutil.rmtree(self.home)
        self.home.mkdir()
        self.assertEqual(self.sync("push", "nvim", "zsh").returncode, 0)
        self.assertEqual(self.zsh.read_text(), "alias a=b\n")
        self.assertTrue((self.nvim / "lua/old.lua").exists())

    def test_push_puts_the_tokeneconomizer_settings_beside_its_state(self):
        repo = self.root / "dotfiles/tokeneconomizer/config.json"
        repo.parent.mkdir()
        shutil.copy(SCRIPT.parent.parent / "dotfiles/tokeneconomizer/config.json", repo)
        self.commit()
        state = self.home / ".tokeneconomizer"
        facts = state / "repos/key/facts.json"
        facts.parent.mkdir(parents=True)
        facts.write_text("learned\n")
        self.assertEqual(self.sync("push", "tokeneconomizer").returncode, 0)
        self.assertEqual((state / "config.json").read_bytes(), repo.read_bytes())
        self.assertEqual(facts.read_text(), "learned\n")
        self.env["TOKENECONOMIZER_HOME"] = str(self.home / "elsewhere")
        self.assertEqual(self.sync("push", "tokeneconomizer").returncode, 0)
        self.assertEqual((self.home / "elsewhere/config.json").read_bytes(), repo.read_bytes())

    def test_push_refuses_on_a_branch_without_the_config(self):
        self.git("rm", "-r", "--quiet", "--cached", "dotfiles/nvim")
        self.git("commit", "--quiet", "-m", "x")  # the files stay, and the branch no longer has them
        self.refuses("push", "nvim", names="nvim")
        self.git("add", ".")  # staged is not committed
        self.refuses("push", "nvim", names="nvim")

    def test_pull_refuses_uncommitted_changes_in_the_repository(self):
        self.repo_zsh.write_text("alias a=mine\n")
        self.refuses("pull", "zsh", names="zsh")

    def test_pull_refuses_secrets_and_the_home_path(self):
        login = "ey" + "JhbGciOiJIUzI1NiJ9.notareallogin"
        for line in (f"x {TOKEN}", "export MY_API_KEY=abc123", 'api_key = "' + "abcd1234" * 3 + '"', f"x {login}", f"cd {self.home}/x"):
            with self.subTest(line):
                self.zsh.write_text(f"alias a=b\n{line}\n")
                self.refuses("pull", "zsh", names=".zshrc:2")

    def test_pull_accepts_code_that_only_mentions_tokens(self):
        self.zsh.write_text('tokens = keys.trim()\nexport MY_TOKEN="$(security find-generic-password -w)"\n')
        self.assertEqual(self.sync("pull", "zsh").returncode, 0)

    def test_pull_refuses_a_missing_live_config(self):
        self.zsh.unlink()
        self.refuses("pull", "zsh", names="zsh")

    def add_hooks(self):
        """The repository's own omp and cursor files, committed."""
        for name in ("omp", "cursor", "copilot"):
            shutil.copytree(SCRIPT.parent.parent / "dotfiles" / name, self.root / "dotfiles" / name, symlinks=True, ignore=shutil.ignore_patterns("__pycache__"))
        self.commit()
        return self.home / ".omp/agent", self.home / ".cursor"

    def test_push_of_hooks_keeps_what_else_is_in_the_folder(self):
        agent, cursor = self.add_hooks()
        for path, text in ((agent / "config.yml", "a: 1\n"), (agent / "hooks/pre/mine.ts", "mine\n"), (cursor / "hooks/mine.sh", "mine\n"),
                           (cursor / "hooks/outbound-secrets.py", "old\n"), (cursor / "hooks.json", '{"version": 1, "hooks": {}}')):
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(text)
        result = self.sync("push", "omp", "cursor")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual([(agent / "config.yml").read_text(), (agent / "hooks/pre/mine.ts").read_text(), (cursor / "hooks/mine.sh").read_text()], ["a: 1\n", "mine\n", "mine\n"])
        self.assertTrue((agent / "hooks/pre/secret-guard.ts").is_file() and (agent / "secrets.yml").is_file())
        self.assertIn("failClosed", (cursor / "hooks.json").read_text())
        saved = list((self.home / ".local/state/dotfiles-backup").rglob("outbound-secrets.py"))
        self.assertEqual([p.read_text() for p in saved], ["old\n"])

    def test_push_refuses_to_drop_a_hook_or_a_rule_of_mine(self):
        agent, cursor = self.add_hooks()
        for path, text, name in ((cursor / "hooks.json", '{"version": 1, "hooks": {"stop": [{"command": "mine"}]}}', "cursor"),
                                 (cursor / "hooks.json", "not json", "cursor"),
                                 (agent / "secrets.yml", "- type: plain\n  content: my-own-value\n", "omp")):
            with self.subTest(text):
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(text)
                self.refuses("push", "zsh", name, names=path.name)
                path.unlink()

    def test_push_updates_a_rule_that_an_earlier_commit_had(self):
        agent, _ = self.add_hooks()
        self.assertEqual(self.sync("push", "omp").returncode, 0)
        rules = self.root / "dotfiles/omp/secrets.yml"
        rules.write_text("- type: regex\n  content: 'new'\n")
        self.commit()
        self.assertEqual(self.sync("push", "omp").returncode, 0)
        self.assertEqual((agent / "secrets.yml").read_text(), rules.read_text())

    def test_a_named_omp_profile_gets_its_own_copy(self):
        self.add_hooks()
        self.env["OMP_PROFILE"] = "work"
        self.assertEqual(self.sync("push", "omp").returncode, 0)
        self.assertTrue((self.home / ".omp/profiles/work/agent/hooks/pre/secret-guard.ts").is_file())
        self.assertFalse((self.home / ".omp/agent").exists())

    def test_pull_of_hooks_takes_the_shipped_files_and_no_secret_value(self):
        agent, _ = self.add_hooks()
        self.assertEqual(self.sync("push", "omp", "cursor").returncode, 0)
        result = self.sync("pull", "omp", "cursor")
        self.assertEqual(result.returncode, 0, result.stderr)
        with (agent / "secrets.yml").open("a") as rules:
            rules.write("- type: plain\n  content: my-own-value\n")
        self.refuses("pull", "omp", names="secrets.yml")

    def test_copilot_gets_cursors_script_as_a_file_beside_other_hooks(self):
        self.add_hooks()
        other = self.home / ".copilot/hooks/mine.json"
        other.parent.mkdir(parents=True)
        other.write_text("{}")
        for command in ("push", "pull"):
            result = self.sync(command, "copilot")
            self.assertEqual(result.returncode, 0, result.stderr)
        script = self.home / ".copilot/hooks/outbound-secrets.py"
        self.assertFalse(script.is_symlink())
        self.assertEqual(script.read_bytes(), (self.root / "dotfiles/cursor/hooks/outbound-secrets.py").read_bytes())
        self.assertTrue((self.root / "dotfiles/copilot/hooks/outbound-secrets.py").is_symlink())
        self.assertEqual(other.read_text(), "{}")

    def test_lazygit_syncs_only_config_yml_and_leaves_state_alone(self):
        repo_lg = self.root / "dotfiles/lazygit/config.yml"
        live_lg = self.home / "Library/Application Support/lazygit/config.yml"
        state = live_lg.parent / "state.yml"
        repo_lg.parent.mkdir(parents=True)
        repo_lg.write_text("update:\n  method: never\n")
        self.commit()
        state.parent.mkdir(parents=True)
        state.write_text("lastupdatecheck: 0\n")

        self.assertEqual(self.sync("push", "lazygit").returncode, 0)
        self.assertEqual(live_lg.read_text(), "update:\n  method: never\n")
        self.assertEqual(state.read_text(), "lastupdatecheck: 0\n")

        live_lg.write_text("update:\n  method: never\ngui:\n  sidePanelWidth: 0.30\n")
        self.assertEqual(self.sync("pull", "lazygit").returncode, 0)
        self.assertEqual(repo_lg.read_text(), live_lg.read_text())
        self.assertEqual(state.read_text(), "lastupdatecheck: 0\n")

    def test_wrong_words_do_nothing(self):
        for words in (["push"], ["pull", "vim"], ["sync", "nvim"]):
            with self.subTest(words):
                self.refuses(*words, names="Names:")

if __name__ == "__main__":
    unittest.main(verbosity=1)
