#!/usr/bin/env python3
"""Unit and integration tests for ~/.local/bin/wiki-sync (LOCAL-01)."""

from __future__ import annotations

import json
import os
import stat
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parent.parent
WIKI_SYNC_BIN = REPO_ROOT / "dot_local" / "bin" / "executable_wiki-sync"


def git(*args: str, cwd: Path | None = None, env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
    merged_env = dict(os.environ)
    if env:
        merged_env.update(env)
    return subprocess.run(
        ["git", *args],
        cwd=str(cwd) if cwd else None,
        env=merged_env,
        capture_output=True,
        text=True,
        check=True,
    )


class WikiSyncTests(unittest.TestCase):
    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.root = Path(self._tmp.name).resolve()
        self.git_env = {
            "GIT_AUTHOR_NAME": "Test User",
            "GIT_AUTHOR_EMAIL": "test@example.com",
            "GIT_COMMITTER_NAME": "Test User",
            "GIT_COMMITTER_EMAIL": "test@example.com",
        }

    def tearDown(self) -> None:
        self._tmp.cleanup()

    def write_cfg(self, contexts: dict) -> Path:
        cfg_path = self.root / "memory-contexts.json"
        cfg_path.write_text(json.dumps({"version": 1, "contexts": contexts}), encoding="utf-8")
        return cfg_path

    def run_sync(self, cfg_path: Path, *args: str, extra_env: dict[str, str] | None = None) -> subprocess.CompletedProcess[str]:
        env = dict(os.environ)
        env["WIKI_CTX_CONFIG"] = str(cfg_path)
        if extra_env:
            env.update(extra_env)
        return subprocess.run(
            [sys.executable, str(WIKI_SYNC_BIN), *args],
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    def create_bare_remote_with_commit(self, name: str = "wiki.git") -> tuple[Path, Path]:
        bare = self.root / "remotes" / name
        seed = self.root / "seed" / name.replace(".git", "")
        bare.parent.mkdir(parents=True, exist_ok=True)
        seed.mkdir(parents=True, exist_ok=True)
        git("init", "--bare", "-b", "main", str(bare))
        git("init", "-b", "main", str(seed))
        (seed / "index.md").write_text("# Seed\n", encoding="utf-8")
        git("add", "index.md", cwd=seed)
        git("commit", "-m", "init", cwd=seed, env=self.git_env)
        git("remote", "add", "origin", str(bare), cwd=seed)
        git("push", "-u", "origin", "main", cwd=seed)
        return bare, seed

    def test_clones_remote_backed_wiki_if_absent_and_pulls_rebase_when_clean(self) -> None:
        bare, seed = self.create_bare_remote_with_commit()
        work_wiki = self.root / "work-wiki"
        cfg = self.write_cfg({
            "work": {"enabled": True, "project_dirs": [], "wiki_dir": str(work_wiki), "wiki_url": str(bare), "git_domains": []},
            "personal": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
        })

        res_clone = self.run_sync(cfg, "work")
        self.assertEqual(res_clone.returncode, 0, msg=res_clone.stderr)
        self.assertTrue((work_wiki / ".git").is_dir())
        self.assertEqual((work_wiki / "index.md").read_text(encoding="utf-8"), "# Seed\n")

        # Push a second commit to bare remote and sync again
        (seed / "page.md").write_text("# Page 2\n", encoding="utf-8")
        git("add", "page.md", cwd=seed)
        git("commit", "-m", "page 2", cwd=seed, env=self.git_env)
        git("push", "origin", "main", cwd=seed)

        res_pull = self.run_sync(cfg, "work")
        self.assertEqual(res_pull.returncode, 0, msg=res_pull.stderr)
        self.assertTrue((work_wiki / "page.md").is_file())

    def test_dirty_tree_warns_and_skips_unless_autostash(self) -> None:
        bare, seed = self.create_bare_remote_with_commit()
        work_wiki = self.root / "work-wiki"
        cfg = self.write_cfg({
            "work": {"enabled": True, "project_dirs": [], "wiki_dir": str(work_wiki), "wiki_url": str(bare), "git_domains": []},
            "personal": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
        })

        self.assertEqual(self.run_sync(cfg, "work").returncode, 0)

        # Remote advances
        (seed / "remote.md").write_text("# Remote\n", encoding="utf-8")
        git("add", "remote.md", cwd=seed)
        git("commit", "-m", "remote update", cwd=seed, env=self.git_env)
        git("push", "origin", "main", cwd=seed)

        # Local has uncommitted change
        (work_wiki / "index.md").write_text("# Local Edit\n", encoding="utf-8")

        res_skip = self.run_sync(cfg, "work")
        self.assertEqual(res_skip.returncode, 0, msg=res_skip.stderr)
        self.assertIn("uncommitted", res_skip.stderr.lower())
        self.assertFalse((work_wiki / "remote.md").exists())

        res_stash = self.run_sync(cfg, "work", "--autostash")
        self.assertEqual(res_stash.returncode, 0, msg=res_stash.stderr)
        self.assertTrue((work_wiki / "remote.md").is_file())
        self.assertEqual((work_wiki / "index.md").read_text(encoding="utf-8"), "# Local Edit\n")

    def test_offline_or_unreachable_remote_warns_and_exits_zero(self) -> None:
        bare, _ = self.create_bare_remote_with_commit()
        work_wiki = self.root / "work-wiki"
        cfg = self.write_cfg({
            "work": {"enabled": True, "project_dirs": [], "wiki_dir": str(work_wiki), "wiki_url": str(bare), "git_domains": []},
            "personal": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
        })
        self.assertEqual(self.run_sync(cfg, "work").returncode, 0)

        # Remove remote to simulate unreachable origin
        import shutil
        shutil.rmtree(bare)
        res_offline = self.run_sync(cfg, "work")
        self.assertEqual(res_offline.returncode, 0, msg=res_offline.stderr)
        self.assertIn("warning", res_offline.stderr.lower())

        # Also test unreachable clone when wiki_dir does not exist yet
        absent_wiki = self.root / "absent-wiki"
        cfg2 = self.write_cfg({
            "work": {"enabled": True, "project_dirs": [], "wiki_dir": str(absent_wiki), "wiki_url": str(self.root / "missing-remote.git"), "git_domains": []},
            "personal": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
        })
        res_clone_offline = self.run_sync(cfg2, "work")
        self.assertEqual(res_clone_offline.returncode, 0, msg=res_clone_offline.stderr)
        self.assertIn("warning", res_clone_offline.stderr.lower())

    def test_local_only_personal_wiki_verified_without_remote_sync(self) -> None:
        personal_wiki = self.root / "personal-wiki"
        personal_wiki.mkdir()
        (personal_wiki / "index.md").write_text("# Personal\n", encoding="utf-8")

        cfg = self.write_cfg({
            "work": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
            "personal": {"enabled": True, "project_dirs": [], "wiki_dir": str(personal_wiki), "wiki_url": "", "git_domains": []},
        })
        res = self.run_sync(cfg, "personal")
        self.assertEqual(res.returncode, 0, msg=res.stderr)
        self.assertIn("personal", res.stdout.lower())

        # Missing local-only directory fails non-zero
        cfg_missing = self.write_cfg({
            "work": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
            "personal": {"enabled": True, "project_dirs": [], "wiki_dir": str(self.root / "missing-personal"), "wiki_url": "", "git_domains": []},
        })
        res_missing = self.run_sync(cfg_missing, "personal")
        self.assertNotEqual(res_missing.returncode, 0)

    def test_all_skips_unconfigured_while_explicit_unconfigured_fails(self) -> None:
        cfg = self.write_cfg({
            "work": {"enabled": True, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
            "personal": {"enabled": True, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
        })
        res_all = self.run_sync(cfg, "all")
        self.assertEqual(res_all.returncode, 0, msg=res_all.stderr)

        res_work = self.run_sync(cfg, "work")
        self.assertNotEqual(res_work.returncode, 0)

    def test_check_flag_runs_zensical_build_strict_when_config_present(self) -> None:
        personal_wiki = self.root / "personal-wiki"
        (personal_wiki / "docs").mkdir(parents=True)
        (personal_wiki / "zensical.toml").write_text('[project]\nsite_name = "Personal"\n', encoding="utf-8")
        (personal_wiki / "docs" / "index.md").write_text("# Home\n", encoding="utf-8")

        fake_bin = self.root / "bin"
        fake_bin.mkdir()
        marker = self.root / "zensical_called.txt"
        zensical_stub = fake_bin / "zensical"
        zensical_stub.write_text(
            f"#!/usr/bin/env bash\necho \"$*\" > '{marker}'\n",
            encoding="utf-8",
        )
        zensical_stub.chmod(zensical_stub.stat().st_mode | stat.S_IXUSR)

        cfg = self.write_cfg({
            "work": {"enabled": False, "project_dirs": [], "wiki_dir": "", "wiki_url": "", "git_domains": []},
            "personal": {"enabled": True, "project_dirs": [], "wiki_dir": str(personal_wiki), "wiki_url": "", "git_domains": []},
        })
        res = self.run_sync(cfg, "personal", "--check", extra_env={"PATH": f"{fake_bin}:{os.environ.get('PATH', '')}"})
        self.assertEqual(res.returncode, 0, msg=res.stderr)
        self.assertTrue(marker.is_file())
        called_args = marker.read_text(encoding="utf-8")
        self.assertIn("build", called_args)
        self.assertIn("--strict", called_args)
        self.assertIn(str(personal_wiki / "zensical.toml"), called_args)


if __name__ == "__main__":
    unittest.main()
