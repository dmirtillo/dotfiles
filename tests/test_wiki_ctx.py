"""Unit and edge-case tests for dot_local/bin/executable_wiki-ctx."""

from __future__ import annotations

import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from typing import Any

REPO_ROOT = Path(__file__).resolve().parent.parent
WIKI_CTX_BIN = REPO_ROOT / "dot_local" / "bin" / "executable_wiki-ctx"


class WikiCtxTestCase(unittest.TestCase):
    """Test suite verifying fail-closed behavior of wiki-ctx."""

    def setUp(self) -> None:
        self.tmp = tempfile.TemporaryDirectory()
        self.root = Path(self.tmp.name)
        self.work_dir = self.root / "work"
        self.personal_dir = self.root / "personal"
        self.work_wiki = self.root / "external-work-wiki"
        self.personal_wiki = self.root / "external-personal-wiki"
        self.cloud_storage = self.root / "CloudStorage" / "Work Tasks"
        self.unmapped_dir = self.root / "unmapped"

        for directory in (
            self.work_dir,
            self.personal_dir,
            self.work_wiki,
            self.personal_wiki,
            self.cloud_storage,
            self.unmapped_dir,
        ):
            directory.mkdir(parents=True, exist_ok=True)

        self.config_path = self.root / "memory-contexts.json"
        self.write_config(self.default_config())

    def tearDown(self) -> None:
        self.tmp.cleanup()

    def default_config(self) -> dict[str, Any]:
        return {
            "version": 1,
            "contexts": {
                "work": {
                    "enabled": True,
                    "project_dirs": [str(self.work_dir)],
                    "wiki_dir": str(self.work_wiki),
                    "wiki_url": "ssh://git@git.example.com:2222/team/wiki.git",
                    "git_domains": ["git.example.com", "bitbucket.org/work-org"],
                },
                "personal": {
                    "enabled": True,
                    "project_dirs": [str(self.personal_dir)],
                    "wiki_dir": str(self.personal_wiki),
                    "wiki_url": "",
                    "git_domains": ["github.com/personal-user", "codeberg.org"],
                },
            },
        }

    def write_config(self, payload: dict[str, Any] | str) -> Path:
        if isinstance(payload, str):
            self.config_path.write_text(payload, encoding="utf-8")
        else:
            self.config_path.write_text(json.dumps(payload), encoding="utf-8")
        return self.config_path

    def run_cli(
        self,
        *args: str,
        cwd: Path | None = None,
        config_path: Path | None = None,
    ) -> subprocess.CompletedProcess[str]:
        env = os.environ.copy()
        env["WIKI_CTX_CONFIG"] = str(config_path or self.config_path)
        return subprocess.run(
            [sys.executable, str(WIKI_CTX_BIN), *args],
            cwd=str(cwd or self.root),
            env=env,
            capture_output=True,
            text=True,
            check=False,
        )

    def init_git_repo(self, repo_dir: Path, remote_url: str | None = None) -> Path:
        repo_dir.mkdir(parents=True, exist_ok=True)
        subprocess.run(["git", "init", "-q", str(repo_dir)], check=True)
        if remote_url:
            subprocess.run(
                ["git", "-C", str(repo_dir), "remote", "add", "origin", remote_url],
                check=True,
            )
        return repo_dir

    def test_plain_directories_and_default_pwd(self) -> None:
        res_work = self.run_cli(str(self.work_dir))
        self.assertEqual(res_work.returncode, 0, res_work.stderr)
        self.assertEqual(res_work.stdout.strip(), "work")

        res_personal = self.run_cli(cwd=self.personal_dir)
        self.assertEqual(res_personal.returncode, 0, res_personal.stderr)
        self.assertEqual(res_personal.stdout.strip(), "personal")

    def test_paths_with_spaces_and_file_inside_git_repo(self) -> None:
        spaced_repo = self.init_git_repo(
            self.work_dir / "client project with spaces",
            "ssh://git@git.example.com:2222/team/repo.git",
        )
        nested_dir = spaced_repo / "sub dir"
        nested_dir.mkdir()
        target_file = nested_dir / "notes.md"
        target_file.write_text("# notes\n", encoding="utf-8")

        res_dir = self.run_cli(str(nested_dir))
        self.assertEqual(res_dir.returncode, 0, res_dir.stderr)
        self.assertEqual(res_dir.stdout.strip(), "work")

        res_file = self.run_cli(str(target_file))
        self.assertEqual(res_file.returncode, 0, res_file.stderr)
        self.assertEqual(res_file.stdout.strip(), "work")

    def test_shallow_symlinks_cloudstorage_and_depth_limit(self) -> None:
        # Depth 1 symlink -> CloudStorage target with spaces
        link_d1 = self.work_dir / "tasks"
        try:
            link_d1.symlink_to(self.cloud_storage, target_is_directory=True)
        except OSError as exc:
            if getattr(exc, 'winerror', None) == 1314:
                self.skipTest('Creating Windows symlinks requires Developer Mode or privileges')
            raise
        sub_in_cloud = self.cloud_storage / "sprint 1"
        sub_in_cloud.mkdir()

        res_d1 = self.run_cli("--json", str(sub_in_cloud))
        self.assertEqual(res_d1.returncode, 0, res_d1.stderr)
        payload = json.loads(res_d1.stdout)
        self.assertEqual(payload["context"], "work")
        self.assertEqual(payload["match_source"], "symlink_project_dir")
        self.assertEqual(payload["resolved_path"], os.path.realpath(sub_in_cloud))

        # Depth 2 symlink -> external dir
        depth2_target = self.root / "external-depth2"
        depth2_target.mkdir()
        (self.work_dir / "group").mkdir()
        (self.work_dir / "group" / "repo-link").symlink_to(depth2_target)

        res_d2 = self.run_cli("--json", str(depth2_target))
        self.assertEqual(res_d2.returncode, 0, res_d2.stderr)
        self.assertEqual(json.loads(res_d2.stdout)["match_source"], "symlink_project_dir")

        # Depth 3 symlink must NOT be indexed (fail closed)
        depth3_target = self.root / "external-depth3"
        depth3_target.mkdir()
        deep_parent = self.work_dir / "a" / "b"
        deep_parent.mkdir(parents=True)
        (deep_parent / "too-deep").symlink_to(depth3_target)

        res_d3 = self.run_cli(str(depth3_target))
        self.assertNotEqual(res_d3.returncode, 0)

    def test_shared_or_nested_wiki_fails_closed(self) -> None:
        for target in (self.work_wiki, self.work_wiki / 'child', self.work_dir):
            cfg = self.default_config()
            cfg['contexts']['personal']['wiki_dir'] = str(target)
            self.write_config(cfg)
            self.assertNotEqual(self.run_cli('--json', str(self.personal_dir)).returncode, 0)

    def test_direct_wiki_dir_outside_project_dirs(self) -> None:
        res_work = self.run_cli("--json", str(self.work_wiki))
        self.assertEqual(res_work.returncode, 0, res_work.stderr)
        data = json.loads(res_work.stdout)
        self.assertEqual(data["context"], "work")
        self.assertEqual(data["match_source"], "wiki_dir")

        res_personal = self.run_cli("--json", str(self.personal_wiki))
        self.assertEqual(res_personal.returncode, 0, res_personal.stderr)
        self.assertEqual(json.loads(res_personal.stdout)["context"], "personal")
        self.assertEqual(json.loads(res_personal.stdout)["match_source"], "wiki_dir")

    def test_unmapped_and_sibling_prefix_collision(self) -> None:
        res_unmapped = self.run_cli(str(self.unmapped_dir))
        self.assertNotEqual(res_unmapped.returncode, 0)
        self.assertIn("unmapped", res_unmapped.stderr.lower())

        sibling = self.root / "work-personal"
        sibling.mkdir()
        res_sibling = self.run_cli(str(sibling))
        self.assertNotEqual(res_sibling.returncode, 0)

        cfg = self.default_config()
        cfg["contexts"]["personal"]["project_dirs"].append(str(sibling))
        self.write_config(cfg)
        res_sibling_mapped = self.run_cli(str(sibling))
        self.assertEqual(res_sibling_mapped.returncode, 0, res_sibling_mapped.stderr)
        self.assertEqual(res_sibling_mapped.stdout.strip(), "personal")

    def test_overlapping_roots_fail_closed(self) -> None:
        overlap = self.work_dir / "shared-overlap"
        overlap.mkdir()
        cfg = self.default_config()
        cfg["contexts"]["personal"]["project_dirs"].append(str(overlap))
        self.write_config(cfg)

        res = self.run_cli(str(overlap))
        self.assertNotEqual(res.returncode, 0)
        self.assertIn("ambiguous", res.stderr.lower())

    def test_missing_or_invalid_config_fail_closed(self) -> None:
        missing = self.root / "does-not-exist.json"
        res_missing = self.run_cli(str(self.work_dir), config_path=missing)
        self.assertEqual(res_missing.returncode, 2)

        self.write_config("{not valid json")
        res_invalid = self.run_cli(str(self.work_dir))
        self.assertEqual(res_invalid.returncode, 2)

        self.write_config({"version": 1})
        res_no_ctx = self.run_cli(str(self.work_dir))
        self.assertEqual(res_no_ctx.returncode, 2)

    def test_work_remotes_allowed_in_work_and_rejected_in_personal(self) -> None:
        remotes = [
            ("ssh-port", "ssh://git@git.example.com:2222/team/repo.git"),
            ("scp", "git@git.example.com:team/repo.git"),
            ("https-org", "https://bitbucket.org/work-org/repo.git"),
        ]
        for idx, (label, url) in enumerate(remotes):
            work_repo = self.init_git_repo(self.work_dir / f"w-{idx}-{label}", url)
            res_w = self.run_cli(str(work_repo))
            self.assertEqual(res_w.returncode, 0, f"{label}: {res_w.stderr}")
            self.assertEqual(res_w.stdout.strip(), "work")

            personal_repo = self.init_git_repo(self.personal_dir / f"p-{idx}-{label}", url)
            res_p = self.run_cli(str(personal_repo))
            self.assertNotEqual(res_p.returncode, 0, f"{label} should conflict in personal")
            self.assertIn("conflict", res_p.stderr.lower())

    def test_github_oss_fork_in_work_vs_explicit_personal_remotes(self) -> None:
        oss_fork = self.init_git_repo(
            self.work_dir / "oss-fork",
            "https://github.com/oss-org/fork.git",
        )
        res_oss = self.run_cli(str(oss_fork))
        self.assertEqual(res_oss.returncode, 0, res_oss.stderr)
        self.assertEqual(res_oss.stdout.strip(), "work")

        personal_gh_https = self.init_git_repo(
            self.work_dir / "personal-gh-https",
            "https://github.com/personal-user/private.git",
        )
        res_gh_https = self.run_cli(str(personal_gh_https))
        self.assertNotEqual(res_gh_https.returncode, 0)
        self.assertIn("conflict", res_gh_https.stderr.lower())

        personal_gh_scp = self.init_git_repo(
            self.work_dir / "personal-gh-scp",
            "git@github.com:personal-user/private.git",
        )
        res_gh_scp = self.run_cli(str(personal_gh_scp))
        self.assertNotEqual(res_gh_scp.returncode, 0)

        personal_codeberg = self.init_git_repo(
            self.work_dir / "personal-codeberg",
            "https://codeberg.org/someone/repo.git",
        )
        res_cb = self.run_cli(str(personal_codeberg))
        self.assertNotEqual(res_cb.returncode, 0)

        # Verify host:org colon normalization in personal git_domains
        cfg = self.default_config()
        cfg["contexts"]["personal"]["git_domains"] = ["github.com:personal-user"]
        self.write_config(cfg)
        res_colon = self.run_cli(str(personal_gh_scp))
        self.assertNotEqual(res_colon.returncode, 0)

    def test_json_output_and_mutually_exclusive_flags(self) -> None:
        res = self.run_cli("--json", str(self.work_dir))
        self.assertEqual(res.returncode, 0, res.stderr)
        data = json.loads(res.stdout)
        self.assertEqual(
            set(data.keys()),
            {"context", "wiki_dir", "wiki_url", "resolved_path", "match_source"},
        )
        self.assertEqual(data["context"], "work")
        self.assertEqual(data["wiki_dir"], str(self.work_wiki))
        self.assertEqual(data["wiki_url"], "ssh://git@git.example.com:2222/team/wiki.git")
        self.assertEqual(data["resolved_path"], os.path.realpath(self.work_dir))
        self.assertEqual(data["match_source"], "project_dir")

        res_conflict_flags = self.run_cli("--json", "--wiki-dir", str(self.work_dir))
        self.assertNotEqual(res_conflict_flags.returncode, 0)

    def test_wiki_dir_flag_and_empty_wiki_dir_fail_closed(self) -> None:
        res_ok = self.run_cli("--wiki-dir", str(self.work_dir))
        self.assertEqual(res_ok.returncode, 0, res_ok.stderr)
        self.assertEqual(res_ok.stdout.strip(), str(self.work_wiki))

        cfg = self.default_config()
        cfg["contexts"]["personal"]["wiki_dir"] = ""
        self.write_config(cfg)
        res_empty = self.run_cli("--wiki-dir", str(self.personal_dir))
        self.assertNotEqual(res_empty.returncode, 0)

    def test_disabled_context_fails_closed(self) -> None:
        cfg = self.default_config()
        cfg["contexts"]["work"]["enabled"] = False
        self.write_config(cfg)

        res = self.run_cli(str(self.work_dir))
        self.assertNotEqual(res.returncode, 0)


if __name__ == "__main__":
    unittest.main()
