#!/usr/bin/env bash
set -euo pipefail

# Pre-commit anti-leak guard for dotfiles:
# 1) Blocks staging local AI memory stores, wiki clones, or index/cache files.
# 2) Scans staged diff additions against private values in local chezmoi.toml.

blocked_files=""
while IFS= read -r path; do
  [ -z "$path" ] && continue
  case "$path" in
    .wiki/*|*/.wiki/*|.mempalace*|*/.mempalace*|*memory-contexts.json|*tantivy*|*opencode-memory-scratch*|*memory*.sqlite*|*memory*.db*|.wiki-cache/*|*/.wiki-cache/*|.llm-wiki-cache/*|*/.llm-wiki-cache/*)
      blocked_files="${blocked_files}${path}"$'\n'
      ;;
  esac
done < <(git diff --cached --name-only --diff-filter=ACM)

if [ -n "$blocked_files" ]; then
  printf 'ERROR: blocked memory/wiki artifact(s) staged for commit:\n%s' "$blocked_files" >&2
  exit 1
fi

CHEZMOI_TOML_PATH="${CHEZMOI_TOML_PATH:-$HOME/.config/chezmoi/chezmoi.toml}"

python3 - "$CHEZMOI_TOML_PATH" <<'PYEOF'
import os
import re
import subprocess
import sys
import tomllib
from pathlib import Path
from urllib.parse import urlsplit

toml_path = Path(os.path.expanduser(sys.argv[1]))
if not toml_path.is_file():
    sys.exit(0)

try:
    with toml_path.open("rb") as fh:
        data = tomllib.load(fh).get("data", {})
except (OSError, tomllib.TOMLDecodeError) as exc:
    print(f"ERROR: failed to parse {toml_path}: {exc}", file=sys.stderr)
    sys.exit(1)

if not isinstance(data, dict):
    sys.exit(0)

GENERIC_TOKENS = {
    "", "~", ".", "..", "users", "home", "projects", "work", "personal", "wiki",
    "github.com", "bitbucket.org", "gitlab.com", "example.com", "example.org",
    "tmp", "var", "opt", "etc", "usr", "bin", "local", "share", "config",
    "opencode", "dotfiles", "software", "tasks", "academy", "docs", "documentation",
    "devops", "src", "git", "ssh", "https", "http", "org", "team",
}
user = os.environ.get("USER", "").strip().lower()
if user:
    GENERIC_TOKENS.add(user)

checks: list[tuple[str, str]] = []  # (category, lowercase_token)


def add_token(category: str, raw: str) -> None:
    tok = raw.strip().lower()
    if len(tok) >= 4 and tok not in GENERIC_TOKENS:
        checks.append((category, tok))


def split_csv(val: object) -> list[str]:
    if not isinstance(val, str):
        return []
    return [item.strip() for item in val.split(",") if item.strip()]


work_email = data.get("work_email", "")
if isinstance(work_email, str) and work_email.strip():
    add_token("work_email", work_email)

for dom in split_csv(data.get("work_git_domains", "")):
    add_token("work_git_domains", dom)
    norm = dom.replace(":", "/").strip("/")
    for part in norm.split("/"):
        add_token("work_git_domains", part)

for url_key in ("work_wiki_url", "personal_wiki_url"):
    raw_url = data.get(url_key, "")
    if isinstance(raw_url, str) and raw_url.strip():
        add_token(url_key, raw_url)
        parsed = urlsplit(raw_url.strip())
        if parsed.hostname:
            add_token(url_key, parsed.hostname)
        for seg in re.split(r"[:/]", parsed.path):
            seg_clean = seg.removesuffix(".git")
            add_token(url_key, seg_clean)

for dir_key in ("work_wiki_dir", "work_project_dirs"):
    for d in split_csv(data.get(dir_key, "")):
        expanded = os.path.expanduser(d)
        for seg in Path(expanded).parts:
            add_token(dir_key, seg)

if not checks:
    sys.exit(0)

# Deduplicate preserving order
seen: set[tuple[str, str]] = set()
unique_checks: list[tuple[str, str]] = []
for item in checks:
    if item not in seen:
        seen.add(item)
        unique_checks.append(item)

diff_proc = subprocess.run(
    ["git", "diff", "--cached", "-U0", "--no-color", "--diff-filter=ACM"],
    capture_output=True,
    text=True,
    check=False,
)
if diff_proc.returncode != 0:
    print(f"ERROR: git diff --cached failed: {diff_proc.stderr}", file=sys.stderr)
    sys.exit(1)

current_file = "<unknown>"
violations: list[tuple[str, str]] = []
for line in diff_proc.stdout.splitlines():
    if line.startswith("+++ b/"):
        current_file = line[6:]
        continue
    if line.startswith("+++ ") or not line.startswith("+"):
        continue
    added_lower = line[1:].lower()
    for category, token in unique_checks:
        if token in added_lower:
            violations.append((current_file, category))

if violations:
    seen_v: set[tuple[str, str]] = set()
    print("ERROR: staged diff contains private context value(s) from chezmoi.toml:", file=sys.stderr)
    for fname, cat in violations:
        if (fname, cat) not in seen_v:
            seen_v.add((fname, cat))
            print(f"  - {fname} (matched private {cat})", file=sys.stderr)
    sys.exit(1)
PYEOF
