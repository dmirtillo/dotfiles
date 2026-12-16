#!/usr/bin/env bash
set -euo pipefail

# End-to-end local verification & negative leak audit (Phase 18: VER-01, VER-02).
# Safe to run on any machine: all mutations happen inside an isolated $TMPDIR sandbox.

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SANDBOX="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/verify-isolation-XXXXXX")" && pwd -P)"
trap 'rm -rf "$SANDBOX"' EXIT

PASS_COUNT=0

pass() {
  PASS_COUNT=$((PASS_COUNT + 1))
  printf '[PASS] %s\n' "$1"
}

fail() {
  printf '[FAIL] %s\n' "$1" >&2
  exit 1
}

assert_eq() {
  local expected="$1" actual="$2" msg="$3"
  if [ "$expected" != "$actual" ]; then
    fail "$msg (expected='$expected', actual='$actual')"
  fi
}

assert_fail() {
  local msg="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    fail "expected failure: $msg"
  fi
}

write_chezmoi_toml() {
  local path="$1"
  local work_email="$2"
  local work_wiki_dir="$3"
  local work_wiki_url="$4"
  local personal_wiki_dir="$5"
  local personal_wiki_url="$6"
  local work_project_dirs="$7"
  local personal_project_dirs="$8"
  local work_git_domains="$9"
  local personal_git_domains="${10}"
  local gcloud_project="${11:-}"
  local aws_profile="${12:-}"
  local coolify_url="${13:-}"

  mkdir -p "$(dirname "$path")"
  cat > "$path" <<EOF
[data]
  git_name = "Colleague Test"
  git_email = "personal@example.org"
  work_email = "$work_email"
  ssh_keys = ""
  bitbucket_personal_key = ""
  bitbucket_sysadmin_key = ""
  bitbucket_company_key = ""
  gcloud_project = "$gcloud_project"
  gcloud_location = ""
  aws_profile = "$aws_profile"
  coolify_url = "$coolify_url"
  work_wiki_dir = "$work_wiki_dir"
  work_wiki_url = "$work_wiki_url"
  personal_wiki_dir = "$personal_wiki_dir"
  personal_wiki_url = "$personal_wiki_url"
  work_project_dirs = "$work_project_dirs"
  personal_project_dirs = "$personal_project_dirs"
  work_git_domains = "$work_git_domains"
  personal_git_domains = "$personal_git_domains"
EOF
}

apply_profile() {
  local profile="$1"
  local home_dir="$SANDBOX/profiles/$profile/home"
  local cfg_path="$home_dir/.config/chezmoi/chezmoi.toml"
  local state_db="$SANDBOX/profiles/$profile/state.boltdb"
  local cache_dir="$SANDBOX/profiles/$profile/cache"

  HOME="$home_dir" chezmoi apply \
    --source "$REPO_ROOT" \
    --destination "$home_dir" \
    --config "$cfg_path" \
    --persistent-state "$state_db" \
    --cache "$cache_dir" \
    --exclude scripts,externals \
    --force

  # Idempotency: second apply + diff must produce zero changes.
  HOME="$home_dir" chezmoi apply \
    --source "$REPO_ROOT" \
    --destination "$home_dir" \
    --config "$cfg_path" \
    --persistent-state "$state_db" \
    --cache "$cache_dir" \
    --exclude scripts,externals \
    --force

  local diff_out
  diff_out="$(HOME="$home_dir" chezmoi diff \
    --source "$REPO_ROOT" \
    --destination "$home_dir" \
    --config "$cfg_path" \
    --persistent-state "$state_db" \
    --cache "$cache_dir" \
    --exclude scripts,externals)"
  if [ -n "$diff_out" ]; then
    printf '%s\n' "$diff_out" >&2
    fail "chezmoi apply not idempotent for profile '$profile'"
  fi
}

# =============================================================================
# 1. Fresh-colleague 4-profile simulation & chezmoi apply idempotency (VER-02)
# =============================================================================
chezmoi execute-template --init --stdinisatty=false < "$REPO_ROOT/.chezmoi.toml.tmpl" >/dev/null
pass ".chezmoi.toml.tmpl init template renders non-interactively"

# Profile 1: empty / skipped contexts
P_EMPTY="$SANDBOX/profiles/empty/home"
write_chezmoi_toml "$P_EMPTY/.config/chezmoi/chezmoi.toml" "" "" "" "" "" "" "" "" ""
apply_profile "empty"
[ ! -e "$P_EMPTY/.gitconfig-work" ] || fail "empty profile should not deploy .gitconfig-work"
python3 - "$P_EMPTY/.config/opencode/memory-contexts.json" <<'PYEOF'
import json, stat, sys
from pathlib import Path
p = Path(sys.argv[1])
assert stat.S_IMODE(p.stat().st_mode) == 0o600
data = json.loads(p.read_text(encoding="utf-8"))
assert data["contexts"]["work"]["enabled"] is False
assert data["contexts"]["personal"]["enabled"] is False
PYEOF
pass "profile 'empty': chezmoi apply idempotent, 0600 config, contexts disabled"

# Profile 2: personal-only
P_PERSONAL="$SANDBOX/profiles/personal_only/home"
mkdir -p "$P_PERSONAL/projects/personal" "$P_PERSONAL/personal-wiki"
write_chezmoi_toml "$P_PERSONAL/.config/chezmoi/chezmoi.toml" \
  "" "" "" "$P_PERSONAL/personal-wiki" "" "" "$P_PERSONAL/projects/personal" "" "github.com/personal-user"
apply_profile "personal_only"
[ ! -e "$P_PERSONAL/.gitconfig-work" ] || fail "personal_only profile should not deploy .gitconfig-work"
assert_eq "personal" "$(WIKI_CTX_CONFIG="$P_PERSONAL/.config/opencode/memory-contexts.json" "$P_PERSONAL/.local/bin/wiki-ctx" "$P_PERSONAL/projects/personal")" "personal_only wiki-ctx resolves personal"
assert_fail "personal_only wiki-ctx rejects unmapped dir" env WIKI_CTX_CONFIG="$P_PERSONAL/.config/opencode/memory-contexts.json" "$P_PERSONAL/.local/bin/wiki-ctx" "$SANDBOX"
pass "profile 'personal_only': chezmoi apply idempotent, fail-closed routing"

# Profile 3: work-only
P_WORK="$SANDBOX/profiles/work_only/home"
mkdir -p "$P_WORK/projects/work" "$P_WORK/work-wiki"
write_chezmoi_toml "$P_WORK/.config/chezmoi/chezmoi.toml" \
  "worker@work-corp.example" "$P_WORK/work-wiki" "" "" "" "$P_WORK/projects/work" "" "git.work-corp.example" ""
apply_profile "work_only"
[ -f "$P_WORK/.gitconfig-work" ] || fail "work_only profile must deploy .gitconfig-work"
assert_eq "work" "$(WIKI_CTX_CONFIG="$P_WORK/.config/opencode/memory-contexts.json" "$P_WORK/.local/bin/wiki-ctx" "$P_WORK/projects/work")" "work_only wiki-ctx resolves work"
assert_fail "work_only wiki-ctx rejects unmapped dir" env WIKI_CTX_CONFIG="$P_WORK/.config/opencode/memory-contexts.json" "$P_WORK/.local/bin/wiki-ctx" "$SANDBOX"
pass "profile 'work_only': chezmoi apply idempotent, fail-closed routing"

# Profile 4: full work + personal (used for deep canary/git/opencode audit below)
P_FULL="$SANDBOX/profiles/full/home"
WORK_ROOT="$P_FULL/projects/work"
PERSONAL_ROOT="$P_FULL/projects/personal"
WORK_WIKI="$P_FULL/wikis/work-wiki"
PERSONAL_WIKI="$P_FULL/wikis/personal-wiki"
CLOUD_DIR="$P_FULL/Library/CloudStorage/OneDrive-Example/projects"
CLOUD_TASKS="$CLOUD_DIR/tasks"
UNMAPPED_DIR="$SANDBOX/unmapped"
WORK_CANARY="CANARY_WORK_9F3A2B_ONLY"
PERSONAL_CANARY="CANARY_PERSONAL_7C4D1E_ONLY"

mkdir -p "$WORK_ROOT/app" "$WORK_ROOT/client-special" "$PERSONAL_ROOT/app" "$PERSONAL_WIKI" "$CLOUD_TASKS" "$UNMAPPED_DIR"
ln -s "$CLOUD_TASKS" "$WORK_ROOT/tasks"

# Create bare work wiki remote seeded with WORK_CANARY; local-only personal wiki seeded with PERSONAL_CANARY
BARE_WIKI="$SANDBOX/remotes/work-wiki.git"
SEED_WIKI="$SANDBOX/seed/work-wiki"
mkdir -p "$BARE_WIKI" "$SEED_WIKI"
git init --bare -q -b main "$BARE_WIKI"
git init -q -b main "$SEED_WIKI"
printf '# Work Wiki\n\nSecret note: %s\n' "$WORK_CANARY" > "$SEED_WIKI/index.md"
git -C "$SEED_WIKI" add index.md
GIT_AUTHOR_NAME="Test" GIT_AUTHOR_EMAIL="t@example.com" GIT_COMMITTER_NAME="Test" GIT_COMMITTER_EMAIL="t@example.com" \
  git -C "$SEED_WIKI" commit -q -m "seed work canary"
git -C "$SEED_WIKI" remote add origin "$BARE_WIKI"
git -C "$SEED_WIKI" push -q -u origin main

printf '# Personal Wiki\n\nPrivate note: %s\n' "$PERSONAL_CANARY" > "$PERSONAL_WIKI/index.md"

write_chezmoi_toml "$P_FULL/.config/chezmoi/chezmoi.toml" \
  "worker@work-corp.example" \
  "$WORK_WIKI" \
  "$BARE_WIKI" \
  "$PERSONAL_WIKI" \
  "" \
  "$WORK_ROOT" \
  "$PERSONAL_ROOT" \
  "git.work-corp.example,bitbucket.org/work-org" \
  "github.com/personal-user,codeberg.org" \
  "test-gcp-proj" \
  "test-aws-profile" \
  "https://coolify.example.test"

apply_profile "full"
pass "profile 'full': 4-profile fresh-colleague simulation & idempotency verified"

# =============================================================================
# 2. Canary isolation across wiki-sync & wiki-ctx (VER-01)
# =============================================================================
export WIKI_CTX_CONFIG="$P_FULL/.config/opencode/memory-contexts.json"
"$P_FULL/.local/bin/wiki-sync" all >/dev/null

[ -f "$WORK_WIKI/index.md" ] || fail "wiki-sync failed to hydrate work wiki"
grep -q "$WORK_CANARY" "$WORK_WIKI/index.md" || fail "WORK_CANARY missing in hydrated work wiki"
! grep -rq "$PERSONAL_CANARY" "$WORK_WIKI" || fail "PERSONAL_CANARY leaked into work wiki"
! grep -rq "$WORK_CANARY" "$PERSONAL_WIKI" || fail "WORK_CANARY leaked into personal wiki"

assert_eq "work" "$("$P_FULL/.local/bin/wiki-ctx" "$WORK_ROOT/app")" "wiki-ctx resolves work root"
assert_eq "work" "$("$P_FULL/.local/bin/wiki-ctx" "$WORK_ROOT/tasks")" "wiki-ctx resolves CloudStorage symlink as work"
assert_eq "work" "$("$P_FULL/.local/bin/wiki-ctx" "$WORK_WIKI")" "wiki-ctx resolves work wiki dir"
assert_eq "personal" "$("$P_FULL/.local/bin/wiki-ctx" "$PERSONAL_ROOT/app")" "wiki-ctx resolves personal root"
assert_eq "personal" "$("$P_FULL/.local/bin/wiki-ctx" "$PERSONAL_WIKI")" "wiki-ctx resolves personal wiki dir"

WORK_RESOLVED_WIKI="$("$P_FULL/.local/bin/wiki-ctx" --wiki-dir "$WORK_ROOT/tasks")"
PERSONAL_RESOLVED_WIKI="$("$P_FULL/.local/bin/wiki-ctx" --wiki-dir "$PERSONAL_ROOT/app")"
assert_eq "$WORK_WIKI" "$WORK_RESOLVED_WIKI" "work --wiki-dir points strictly to work wiki"
assert_eq "$PERSONAL_WIKI" "$PERSONAL_RESOLVED_WIKI" "personal --wiki-dir points strictly to personal wiki"
! grep -rq "$WORK_CANARY" "$PERSONAL_RESOLVED_WIKI" || fail "WORK_CANARY reachable from personal wiki-dir"
! grep -rq "$PERSONAL_CANARY" "$WORK_RESOLVED_WIKI" || fail "PERSONAL_CANARY reachable from work wiki-dir"

assert_fail "wiki-ctx fails closed on unmapped dir" "$P_FULL/.local/bin/wiki-ctx" "$UNMAPPED_DIR"

mkdir -p "$WORK_ROOT/oss-fork" "$WORK_ROOT/bad-personal" "$PERSONAL_ROOT/bad-work"
git -C "$WORK_ROOT/oss-fork" init -q
git -C "$WORK_ROOT/oss-fork" remote add origin "https://github.com/oss-org/fork.git"
assert_eq "work" "$("$P_FULL/.local/bin/wiki-ctx" "$WORK_ROOT/oss-fork")" "github.com OSS fork allowed inside work"

git -C "$WORK_ROOT/bad-personal" init -q
git -C "$WORK_ROOT/bad-personal" remote add origin "git@github.com:personal-user/private.git"
assert_fail "personal repo inside work fails closed" "$P_FULL/.local/bin/wiki-ctx" "$WORK_ROOT/bad-personal"

git -C "$PERSONAL_ROOT/bad-work" init -q
git -C "$PERSONAL_ROOT/bad-work" remote add origin "ssh://git@git.work-corp.example:2222/team/app.git"
assert_fail "work remote inside personal fails closed" "$P_FULL/.local/bin/wiki-ctx" "$PERSONAL_ROOT/bad-work"
pass "canary isolation & fail-closed wiki-ctx/wiki-sync routing verified"

# =============================================================================
# 3. Git identity routing & ignore isolation (VER-01)
# =============================================================================
cat > "$P_FULL/.gitconfig-local" <<EOF
[includeIf "gitdir:$WORK_ROOT/client-special/"]
	path = $P_FULL/.gitconfig-client
EOF
cat > "$P_FULL/.gitconfig-client" <<'EOF'
[user]
	email = client-override@example.org
EOF

git -C "$WORK_ROOT/app" init -q
git -C "$CLOUD_TASKS" init -q
git -C "$WORK_ROOT/client-special" init -q
git -C "$PERSONAL_ROOT/app" init -q

REMOTE_OUTSIDE="$SANDBOX/outside-custom-port"
mkdir -p "$REMOTE_OUTSIDE"
git -C "$REMOTE_OUTSIDE" init -q
git -C "$REMOTE_OUTSIDE" remote add origin "ssh://git@git.work-corp.example:2222/team/service.git"

(
  export HOME="$P_FULL"
  export GIT_CONFIG_GLOBAL="$P_FULL/.gitconfig"
  export GIT_CONFIG_NOSYSTEM=1

  assert_eq "worker@work-corp.example" "$(git -C "$WORK_ROOT/app" config user.email)" "work git identity"
  assert_eq "worker@work-corp.example" "$(git -C "$WORK_ROOT/tasks" config user.email)" "symlinked CloudStorage git identity"
  assert_eq "worker@work-corp.example" "$(git -C "$REMOTE_OUTSIDE" config user.email)" "custom-port SSH remote git identity"
  assert_eq "personal@example.org" "$(git -C "$PERSONAL_ROOT/app" config user.email)" "personal fallback git identity"
  assert_eq "client-override@example.org" "$(git -C "$WORK_ROOT/client-special" config user.email)" "~/.gitconfig-local override"

  git -C "$WORK_ROOT/app" config --local user.email "repo-local@example.org"
  assert_eq "repo-local@example.org" "$(git -C "$WORK_ROOT/app" config user.email)" "repo-local user.email override"

  mkdir -p "$WORK_WIKI/.mempalace" "$WORK_WIKI/.wiki" "$WORK_WIKI/static"
  touch "$WORK_WIKI/.mempalace/db" "$WORK_WIKI/.wiki/state.json" "$WORK_WIKI/static/app.js"
  assert_fail "global gitignore blocks .mempalace/db" git -C "$WORK_WIKI" add .mempalace/db
  git -C "$WORK_WIKI" add .wiki/state.json static/app.js
)
pass "git identity routing & global ignore verified"

# =============================================================================
# 4. OpenCode V2 mcp.servers split & canary isolation (VER-01)
# =============================================================================
export XDG_CONFIG_HOME="$P_FULL/.config"
export XDG_DATA_HOME="$P_FULL/.local/share"
export XDG_CACHE_HOME="$P_FULL/.cache"
export XDG_STATE_HOME="$P_FULL/.state"
export MISE_TRUSTED_CONFIG_PATHS="$HOME/.config/mise"
export MISE_DATA_DIR="$HOME/.local/share/mise"

mkdir -p \
  "$XDG_DATA_HOME/ecc/.opencode/commands" \
  "$XDG_DATA_HOME/ecc/.opencode/prompts" \
  "$XDG_DATA_HOME/ecc/.opencode/instructions" \
  "$XDG_DATA_HOME/ecc/skills"

# Seed a legacy global wiki MCP to ensure it remains disabled globally
cat > "$XDG_CONFIG_HOME/opencode/opencode.json" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "mcp": {
    "wiki": {
      "type": "local",
      "command": ["llm-wiki-mcp"],
      "enabled": true
    }
  }
}
EOF

STUB_BIN="$SANDBOX/stub_bin"
mkdir -p "$STUB_BIN"
cat > "$STUB_BIN/opencode" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$STUB_BIN/opencode"

RENDERED_SETUP="$SANDBOX/setup-opencode.sh"
HOME="$P_FULL" chezmoi execute-template \
  --source "$REPO_ROOT" \
  --config "$P_FULL/.config/chezmoi/chezmoi.toml" < "$REPO_ROOT/run_onchange_setup-opencode.sh.tmpl" > "$RENDERED_SETUP"
HOME="$P_FULL" PATH="$STUB_BIN:$PATH" bash "$RENDERED_SETUP" >/dev/null

[ ! -e "$CLOUD_DIR/.opencode" ] && [ ! -e "$CLOUD_TASKS/.opencode" ] || fail ".opencode leaked into CloudStorage"

# Inject distinct canary labels in context JSONCs (comment-safe) or check exact config separation
python3 - "$XDG_CONFIG_HOME/opencode/opencode.json" "$WORK_ROOT/.opencode/opencode.jsonc" "$PERSONAL_ROOT/.opencode/opencode.jsonc" "$WORK_CANARY" "$PERSONAL_CANARY" <<'PYEOF'
import json, stat, sys
from pathlib import Path

def load_jsonc(p: Path) -> dict:
    lines = [l for l in p.read_text(encoding="utf-8").splitlines() if not l.lstrip().startswith("//")]
    return json.loads("\n".join(lines))

g_path, w_path, p_path, work_canary, personal_canary = sys.argv[1:6]
for raw in (g_path, w_path, p_path):
    p = Path(raw)
    assert stat.S_IMODE(p.stat().st_mode) == 0o600, f"expected 0600 on {p}"

g_raw = Path(g_path).read_text(encoding="utf-8")
w_raw = Path(w_path).read_text(encoding="utf-8")
p_raw = Path(p_path).read_text(encoding="utf-8")
assert work_canary not in p_raw and personal_canary not in w_raw
assert work_canary not in g_raw and personal_canary not in g_raw

g = load_jsonc(Path(g_path))["mcp"]["servers"]
w = load_jsonc(Path(w_path))["mcp"]["servers"]
p = load_jsonc(Path(p_path))["mcp"]["servers"]

assert g["wiki"]["disabled"] is True
for srv in ("aws-pricing", "gcp-cost", "coolify"):
    if srv in g:
        assert g[srv]["disabled"] is True and g[srv]["pool"] is False

assert "coolify" not in w and "aws-pricing" in w and w["aws-pricing"]["disabled"] is False and w["aws-pricing"]["pool"] is False
if "gcp-cost" in g:
    assert w["gcp-cost"]["disabled"] is False and w["gcp-cost"]["pool"] is False

assert "aws-pricing" not in p and "gcp-cost" not in p
assert "coolify" in p and p["coolify"]["disabled"] is False and p["coolify"]["pool"] is False
PYEOF

if REAL_OPENCODE="$(command -v opencode 2>/dev/null)"; then
  WARN_LOGS="$((cd "$WORK_ROOT/app" && HOME="$P_FULL" "$REAL_OPENCODE" --standalone --print-logs --log-level warn debug config) 2>&1 >/dev/null || true)"
  if echo "$WARN_LOGS" | grep -q "configuration normalization diagnostic"; then
    fail "OpenCode V2 emitted normalization diagnostic: $WARN_LOGS"
  fi

  G_DBG="$((cd "$P_FULL" && HOME="$P_FULL" "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"
  W_DBG="$((cd "$WORK_ROOT/app" && HOME="$P_FULL" "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"
  P_DBG="$((cd "$PERSONAL_ROOT/app" && HOME="$P_FULL" "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"
  S_DBG="$((cd -L "$WORK_ROOT/tasks" && HOME="$P_FULL" OPENCODE_CONFIG="$WORK_ROOT/.opencode/opencode.jsonc" "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"

  python3 - "$G_DBG" "$W_DBG" "$P_DBG" "$S_DBG" "$WORK_WIKI" "$PERSONAL_WIKI" "$WORK_ROOT/.opencode/opencode.jsonc" <<'PYEOF'
import json, sys

g_raw, w_raw, p_raw, s_raw, work_wiki, personal_wiki, work_cfg = sys.argv[1:8]

def merge_servers(raw: str) -> tuple[dict, list[str]]:
    docs = json.loads(raw)
    merged = {}
    paths = []
    for doc in docs:
        if isinstance(doc, dict):
            if "path" in doc:
                paths.append(doc["path"])
            servers = doc.get("info", {}).get("mcp", {}).get("servers", {})
            for name, cfg in servers.items():
                merged[name] = {**merged.get(name, {}), **cfg}
    return merged, paths

g_srv, _ = merge_servers(g_raw)
w_srv, _ = merge_servers(w_raw)
p_srv, _ = merge_servers(p_raw)
s_srv, s_paths = merge_servers(s_raw)

assert g_srv["wiki"]["disabled"] is True
assert g_srv["aws-pricing"]["disabled"] is True
assert g_srv["coolify"]["disabled"] is True

assert w_srv["aws-pricing"]["disabled"] is False
assert w_srv["coolify"]["disabled"] is True
assert personal_wiki not in w_raw

assert p_srv["coolify"]["disabled"] is False
assert p_srv["aws-pricing"]["disabled"] is True
assert work_wiki not in p_raw

assert work_cfg in s_paths
assert s_srv["aws-pricing"]["disabled"] is False
assert s_srv["coolify"]["disabled"] is True
PYEOF
fi
pass "OpenCode V2 mcp.servers isolation & zero-leak config merge verified"

# =============================================================================
# 5. Public repo hygiene & cross-OS Brewfile/Pacfile parity (VER-01, VER-02)
# =============================================================================
python3 - "$REPO_ROOT" "${CHEZMOI_TOML_PATH:-$HOME/.config/chezmoi/chezmoi.toml}" <<'PYEOF'
import os, re, subprocess, sys, tomllib
from pathlib import Path
from urllib.parse import urlsplit

repo_root = Path(sys.argv[1])
toml_path = Path(os.path.expanduser(sys.argv[2]))

tracked = subprocess.check_output(["git", "-C", str(repo_root), "ls-files"], text=True).splitlines()

blocked_patterns = (
    re.compile(r"(^|/)\.wiki(/|$)"),
    re.compile(r"(^|/)\.mempalace"),
    re.compile(r"(^|/)memory-contexts\.json$"),
    re.compile(r"tantivy"),
    re.compile(r"opencode-memory-scratch"),
    re.compile(r"memory.*\.(sqlite|db)"),
)
for f in tracked:
    for pat in blocked_patterns:
        assert not pat.search(f), f"blocked memory/wiki artifact tracked in git: {f}"

# Cross-OS Brewfile / Pacfile parity for unpinned zensical and rumdl
brewfile = (repo_root / "Brewfile").read_text(encoding="utf-8")
pacfile = (repo_root / "Pacfile").read_text(encoding="utf-8")
for pkg in ("zensical", "rumdl"):
    assert re.search(rf'^brew "{pkg}"$', brewfile, re.M), f"Brewfile missing unpinned {pkg}"
    assert re.search(rf'^{pkg}(\s|$)', pacfile, re.M), f"Pacfile missing unpinned {pkg}"

# Private token scan if local chezmoi.toml exists on this machine
if toml_path.is_file():
    data = tomllib.loads(toml_path.read_text(encoding="utf-8")).get("data", {})
    if isinstance(data, dict):
        generic = {
            "", "~", ".", "..", "users", "home", "projects", "work", "personal", "wiki",
            "github.com", "bitbucket.org", "gitlab.com", "example.com", "example.org",
            "tmp", "var", "opt", "etc", "usr", "bin", "local", "share", "config",
            "opencode", "dotfiles", "software", "tasks", "academy", "docs", "documentation",
            "devops", "src", "git", "ssh", "https", "http", "org", "team",
        }
        user = os.environ.get("USER", "").strip().lower()
        if user:
            generic.add(user)
        tokens: list[tuple[str, str]] = []
        def add(cat: str, raw: object) -> None:
            if not isinstance(raw, str):
                return
            t = raw.strip().lower()
            if len(t) >= 4 and t not in generic:
                tokens.append((cat, t))
        def split_csv(val: object) -> list[str]:
            return [x.strip() for x in val.split(",") if x.strip()] if isinstance(val, str) else []
        add("work_email", data.get("work_email"))
        for dom in split_csv(data.get("work_git_domains")):
            add("work_git_domains", dom)
            for part in dom.replace(":", "/").strip("/").split("/"):
                add("work_git_domains", part)
        for k in ("work_wiki_url", "personal_wiki_url"):
            val = data.get(k, "")
            if isinstance(val, str) and val.strip():
                add(k, val)
                p = urlsplit(val.strip())
                if p.hostname:
                    add(k, p.hostname)
                for seg in re.split(r"[:/]", p.path):
                    add(k, seg.removesuffix(".git"))
        for k in ("work_wiki_dir", "work_project_dirs"):
            for d in split_csv(data.get(k)):
                for seg in Path(os.path.expanduser(d)).parts:
                    add(k, seg)
        for f in tracked:
            fp = repo_root / f
            if not fp.is_file():
                continue
            text = fp.read_text(encoding="utf-8", errors="ignore").lower()
            for cat, tok in tokens:
                assert tok not in text, f"private token ({cat}) found in tracked file {f}"
PYEOF
pass "public repo hygiene scan & Brewfile/Pacfile zensical+rumdl parity verified"

# =============================================================================
# 6. Zsh startup performance budget (<120ms) (VER-02)
# =============================================================================
if [ "${VERIFY_SKIP_ZSH_BENCH:-0}" != "1" ] && command -v hyperfine >/dev/null 2>&1 && command -v zsh >/dev/null 2>&1 && [ -f "$HOME/.zshrc" ]; then
  HF_JSON="$SANDBOX/hyperfine.json"
  hyperfine -N --warmup 3 --export-json "$HF_JSON" "zsh -i -c exit" >/dev/null
  MEAN_MS="$(python3 - "$HF_JSON" <<'PYEOF'
import json, sys
data = json.loads(open(sys.argv[1], encoding="utf-8").read())
res = data["results"][0]
mean_s = res["mean"] if "mean" in res else res["summary"]["time_wall_clock"]["mean"]
mean_ms = mean_s * 1000.0
assert mean_ms < 120.0, f"Zsh startup {mean_ms:.1f}ms exceeds 120ms budget"
print(f"{mean_ms:.1f}")
PYEOF
)"
  pass "Zsh startup budget verified (${MEAN_MS}ms < 120ms)"
else
  printf '[SKIP] Zsh startup hyperfine check skipped\n'
fi

printf '\nALL ISOLATION & VERIFICATION CHECKS PASSED (%d checks)\n' "$PASS_COUNT"
