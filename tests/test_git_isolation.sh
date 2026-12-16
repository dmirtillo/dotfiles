#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GITCONFIG_TMPL="$REPO_ROOT/dot_gitconfig.tmpl"
GLOBAL_IGNORE="$REPO_ROOT/private_dot_config/git/ignore"
LEAK_GUARD="$REPO_ROOT/scripts/pre-commit-leak-guard.sh"
MEMORY_GUARD="$REPO_ROOT/dot_local/bin/executable_git-memory-guard"

SANDBOX="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/git-isolation-test-XXXXXX")" && pwd -P)"
trap 'rm -rf "$SANDBOX"' EXIT

assert_eq() {
  local expected="$1" actual="$2" msg="$3"
  if [ "$expected" != "$actual" ]; then
    echo "FAIL: $msg (expected='$expected', actual='$actual')" >&2
    exit 1
  fi
}

assert_fail() {
  local msg="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "FAIL: expected failure for: $msg" >&2
    exit 1
  fi
}

# 1. Git includeIf routing (ISO-02)
SANDBOX_HOME="$SANDBOX/home"
WORK_ROOT="$SANDBOX_HOME/work root"
EXT_TARGET="$SANDBOX/external target"
PERSONAL_ROOT="$SANDBOX_HOME/personal"
mkdir -p "$SANDBOX_HOME/.config/git" "$WORK_ROOT/app" "$WORK_ROOT/client-special" "$EXT_TARGET/repo" "$PERSONAL_ROOT/app"
ln -s "$EXT_TARGET/repo" "$WORK_ROOT/cloud-link"

cp "$GLOBAL_IGNORE" "$SANDBOX_HOME/.config/git/ignore"
cat > "$SANDBOX_HOME/.gitconfig-work" <<'EOF'
[user]
	email = work@example.com
EOF
cat > "$SANDBOX_HOME/.gitconfig-local" <<EOF
[includeIf "gitdir:$WORK_ROOT/client-special/"]
	path = $SANDBOX_HOME/.gitconfig-client
EOF
cat > "$SANDBOX_HOME/.gitconfig-client" <<'EOF'
[user]
	email = client@example.com
EOF

OVERRIDE_JSON="$(python3 - "$WORK_ROOT" <<'PYEOF'
import json, sys
print(json.dumps({
    "git_name": "Test User",
    "git_email": "personal@example.com",
    "work_email": "work@example.com",
    "work_project_dirs": sys.argv[1],
    "work_wiki_dir": "",
    "work_git_domains": "git.example.com,bitbucket.org/work-org",
}))
PYEOF
)"

GITCONFIG_FILE="$SANDBOX/gitconfig"
HOME="$SANDBOX_HOME" chezmoi execute-template --override-data "$OVERRIDE_JSON" < "$GITCONFIG_TMPL" > "$GITCONFIG_FILE"

export HOME="$SANDBOX_HOME"
export GIT_CONFIG_GLOBAL="$GITCONFIG_FILE"
export GIT_CONFIG_NOSYSTEM=1

git -C "$WORK_ROOT/app" init -q
assert_eq "work@example.com" "$(git -C "$WORK_ROOT/app" config user.email)" "work dir with spaces"

git -C "$EXT_TARGET/repo" init -q
assert_eq "work@example.com" "$(git -C "$WORK_ROOT/cloud-link" config user.email)" "symlinked CloudStorage repo"

for remote_spec in \
  "ssh://git@git.example.com:2222/team/app.git" \
  "git@git.example.com:team/app.git" \
  "https://bitbucket.org/work-org/app.git"
do
  rdir="$SANDBOX/outside-$(echo "$remote_spec" | tr -cd '[:alnum:]')"
  mkdir -p "$rdir"
  git -C "$rdir" init -q
  git -C "$rdir" remote add origin "$remote_spec"
  assert_eq "work@example.com" "$(git -C "$rdir" config user.email)" "remote $remote_spec"
done

git -C "$WORK_ROOT/app" config --local user.email "override@example.com"
assert_eq "override@example.com" "$(git -C "$WORK_ROOT/app" config user.email)" "repo-local user.email priority"

git -C "$WORK_ROOT/client-special" init -q
assert_eq "client@example.com" "$(git -C "$WORK_ROOT/client-special" config user.email)" "~/.gitconfig-local override"

git -C "$PERSONAL_ROOT/app" init -q
assert_eq "personal@example.com" "$(git -C "$PERSONAL_ROOT/app" config user.email)" "personal fallback"

# 2. Global ignore vs dedicated wiki repo (ISO-04)
WIKI_REPO="$SANDBOX/wiki-repo"
mkdir -p "$WIKI_REPO/.wiki" "$WIKI_REPO/static" "$WIKI_REPO/.mempalace" "$WIKI_REPO/foo.tantivy"
git -C "$WIKI_REPO" init -q
touch "$WIKI_REPO/.mempalace/db" "$WIKI_REPO/foo.tantivy/idx" "$WIKI_REPO/memory-contexts.json"
touch "$WIKI_REPO/.wiki/state.json" "$WIKI_REPO/static/app.js"

assert_fail "global ignore blocks .mempalace/db" git -C "$WIKI_REPO" add .mempalace/db
assert_fail "global ignore blocks foo.tantivy/idx" git -C "$WIKI_REPO" add foo.tantivy/idx
assert_fail "global ignore blocks memory-contexts.json" git -C "$WIKI_REPO" add memory-contexts.json
git -C "$WIKI_REPO" add .wiki/state.json static/app.js

# 3. git-memory-guard (ISO-04)
GUARD_REPO="$SANDBOX/guard-repo"
mkdir -p "$GUARD_REPO/.wiki" "$GUARD_REPO/.mempalace"
git -C "$GUARD_REPO" init -q
"$MEMORY_GUARD" --install "$GUARD_REPO" >/dev/null
"$MEMORY_GUARD" --install "$GUARD_REPO" >/dev/null  # idempotent

cat > "$GUARD_REPO/.git/hooks/pre-commit" <<'EOF'
#!/usr/bin/env bash
echo "third-party"
EOF
chmod 755 "$GUARD_REPO/.git/hooks/pre-commit"
assert_fail "refuses overwrite of third-party hook without --force" "$MEMORY_GUARD" --install "$GUARD_REPO"
grep -q "third-party" "$GUARD_REPO/.git/hooks/pre-commit"

"$MEMORY_GUARD" --install --force "$GUARD_REPO" >/dev/null
echo "ok" > "$GUARD_REPO/README.md"
git -C "$GUARD_REPO" add README.md
"$MEMORY_GUARD" --check "$GUARD_REPO"

echo "bad" > "$GUARD_REPO/.wiki/index.md"
git -C "$GUARD_REPO" add -f .wiki/index.md
assert_fail "git-memory-guard blocks .wiki/index.md" "$MEMORY_GUARD" --check "$GUARD_REPO"
git -C "$GUARD_REPO" reset -q .wiki/index.md

echo "bad" > "$GUARD_REPO/.mempalace/a"
git -C "$GUARD_REPO" add -f .mempalace/a
assert_fail "git-memory-guard blocks .mempalace/a" "$MEMORY_GUARD" --check "$GUARD_REPO"
git -C "$GUARD_REPO" reset -q .mempalace/a

# 4. pre-commit-leak-guard.sh (ISO-04)
LEAK_REPO="$SANDBOX/leak-repo"
MOCK_TOML="$SANDBOX/mock-chezmoi.toml"
cat > "$MOCK_TOML" <<'EOF'
[data]
  work_email = "secret-worker@internal-corp.example.net"
  work_git_domains = "internal-corp.example.net"
  work_wiki_url = ""
  personal_wiki_url = ""
  work_wiki_dir = ""
  work_project_dirs = ""
EOF

mkdir -p "$LEAK_REPO/.mempalace"
git -C "$LEAK_REPO" init -q
echo "clean content" > "$LEAK_REPO/clean.txt"
git -C "$LEAK_REPO" add clean.txt
(cd "$LEAK_REPO" && CHEZMOI_TOML_PATH="$MOCK_TOML" bash "$LEAK_GUARD")

echo "bad" > "$LEAK_REPO/.mempalace/x"
git -C "$LEAK_REPO" add -f .mempalace/x
assert_fail "pre-commit-leak-guard blocks .mempalace/x" bash -c "cd '$LEAK_REPO' && CHEZMOI_TOML_PATH='$MOCK_TOML' bash '$LEAK_GUARD'"
git -C "$LEAK_REPO" reset -q .mempalace/x

echo "url=https://internal-corp.example.net/team" > "$LEAK_REPO/leak.txt"
git -C "$LEAK_REPO" add leak.txt
assert_fail "pre-commit-leak-guard blocks private domain in diff" bash -c "cd '$LEAK_REPO' && CHEZMOI_TOML_PATH='$MOCK_TOML' bash '$LEAK_GUARD'"
git -C "$LEAK_REPO" reset -q leak.txt

echo "PASS: all git isolation and anti-leak sandbox assertions passed"
