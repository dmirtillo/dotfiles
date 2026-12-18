#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SETUP_TMPL="$REPO_ROOT/run_onchange_setup-opencode.sh.tmpl"
ZSHRC_TMPL="$REPO_ROOT/dot_zshrc.tmpl"
WIKI_CTX_BIN="$REPO_ROOT/dot_local/bin/executable_wiki-ctx"

SANDBOX="$(cd "$(mktemp -d "${TMPDIR:-/tmp}/oc-v2-test-XXXXXX")" && pwd -P)"
trap 'rm -rf "$SANDBOX"' EXIT

export XDG_CONFIG_HOME="$SANDBOX/xdg_config"
export XDG_DATA_HOME="$SANDBOX/xdg_data"
export XDG_CACHE_HOME="$SANDBOX/xdg_cache"
export XDG_STATE_HOME="$SANDBOX/xdg_state"
export MISE_TRUSTED_CONFIG_PATHS="$HOME/.config/mise"
export MISE_DATA_DIR="$HOME/.local/share/mise"

WORK_ROOT="$SANDBOX/projects/work"
PERSONAL_ROOT="$SANDBOX/projects/personal"
WORK_WIKI="$WORK_ROOT/wiki"
PERSONAL_WIKI="$PERSONAL_ROOT/wiki"
CLOUD_DIR="$SANDBOX/Library/CloudStorage/OneDrive-Example/projects"
CLOUD_TASKS="$CLOUD_DIR/tasks"
GIT_ROOT="$SANDBOX/projects/git-repo-root"

mkdir -p \
  "$XDG_CONFIG_HOME/opencode" \
  "$XDG_DATA_HOME/ecc/.opencode/commands" \
  "$XDG_DATA_HOME/ecc/.opencode/prompts" \
  "$XDG_DATA_HOME/ecc/.opencode/instructions" \
  "$XDG_DATA_HOME/ecc/skills" \
  "$WORK_ROOT/sub" \
  "$PERSONAL_ROOT/sub" \
  "$WORK_WIKI/.wiki/scripts" \
  "$PERSONAL_WIKI" \
  "$CLOUD_TASKS" \
  "$GIT_ROOT/.git"

touch "$WORK_WIKI/.wiki/scripts/search.py" "$WORK_WIKI/WIKI.md" "$WORK_WIKI/AGENTS.md"

ln -s "$CLOUD_TASKS" "$WORK_ROOT/tasks"

export WIKI_CTX_CONFIG="$XDG_CONFIG_HOME/opencode/memory-contexts.json"
cat > "$WIKI_CTX_CONFIG" <<EOF
{
  "version": 1,
  "contexts": {
    "work": {
      "enabled": true,
      "project_dirs": ["$WORK_ROOT", "$CLOUD_DIR", "$GIT_ROOT"],
      "wiki_dir": "$WORK_WIKI",
      "wiki_url": "",
      "git_domains": []
    },
    "personal": {
      "enabled": true,
      "project_dirs": ["$PERSONAL_ROOT"],
      "wiki_dir": "$PERSONAL_WIKI",
      "wiki_url": "",
      "git_domains": []
    }
  }
}
EOF

# Seed legacy V1 opencode.json to test V1 -> V2 migration and wiki MCP preservation as disabled
cat > "$XDG_CONFIG_HOME/opencode/opencode.json" <<'EOF'
{
  "$schema": "https://opencode.ai/config.json",
  "agent": null,
  "mcp": {
    "gsd": {
      "type": "local",
      "command": ["gsd-mcp-server", "--no-prompts"],
      "enabled": true
    },
    "wiki": {
      "type": "local",
      "command": ["llm-wiki-mcp"],
      "enabled": true
    }
  }
}
EOF

# Create stub bin dir so plugin sync doesn't touch live caches while keeping real node/tools
STUB_BIN="$SANDBOX/stub_bin"
mkdir -p "$STUB_BIN"
cat > "$STUB_BIN/opencode" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF
chmod +x "$STUB_BIN/opencode"

OVERRIDE_JSON='{"git_name":"Test User","git_email":"test@example.com","ssh_keys":"","gcloud_project":"test-gcp-proj","aws_profile":"test-aws-profile","coolify_url":"https://coolify.example.test"}'
RENDERED_SETUP="$SANDBOX/setup-opencode.sh"
chezmoi execute-template --override-data "$OVERRIDE_JSON" < "$SETUP_TMPL" > "$RENDERED_SETUP"

PATH="$STUB_BIN:$PATH" bash "$RENDERED_SETUP" >/dev/null

# 1. Verify global opencode.json V2 structure & MCP + wiki permission scoping
python3 - "$XDG_CONFIG_HOME/opencode/opencode.json" "$WORK_ROOT/.opencode/opencode.jsonc" "$PERSONAL_ROOT/.opencode/opencode.jsonc" "$XDG_CONFIG_HOME/opencode/plugins/wiki-context/index.js" "$WORK_WIKI" "$PERSONAL_WIKI" <<'PYEOF'
import json
import stat
import sys
from pathlib import Path

def load_jsonc(path_str: str) -> dict:
    raw = Path(path_str).read_text(encoding="utf-8")
    cleaned = "\n".join(line for line in raw.splitlines() if not line.lstrip().startswith("//"))
    return json.loads(cleaned)

global_path, work_path, personal_path, plugin_path, work_wiki, personal_wiki = sys.argv[1:7]
for p in (global_path, work_path, personal_path, plugin_path):
    mode = stat.S_IMODE(Path(p).stat().st_mode)
    assert mode == 0o600, f"expected 0600 for {p}, got {oct(mode)}"

g = load_jsonc(global_path)
expected_plugin_uri = "file://" + str(Path(plugin_path).parent)
assert expected_plugin_uri in g.get("plugins", []), f"expected {expected_plugin_uri} in plugins: {g.get('plugins')}"
assert "agent" not in g, f"expected null agent removed, got {g.get('agent')}"
mcp = g.get("mcp", {})
assert set(mcp.keys()) <= {"servers", "timeout"}, f"unexpected legacy keys under mcp: {list(mcp.keys())}"
servers = mcp.get("servers", {})
assert "gsd" in servers and "enabled" not in servers["gsd"] and not servers["gsd"].get("disabled", False)
assert "wiki" in servers and servers["wiki"].get("disabled") is True and "enabled" not in servers["wiki"]

assert "aws-pricing" in servers and servers["aws-pricing"].get("disabled") is True
assert "coolify" in servers and servers["coolify"].get("disabled") is True
for name in ("aws-pricing", "gcp-cost", "coolify"):
    if name in servers:
        assert servers[name].get("disabled") is True, f"{name} must be disabled globally"
        assert servers[name].get("pool") is False, f"{name} must set pool=false"

w = load_jsonc(work_path)
w_servers = w["mcp"]["servers"]
assert "coolify" not in w_servers, "coolify must not be enabled in work"
assert "aws-pricing" in w_servers, "aws-pricing must be present in work"
for name in ("aws-pricing", "gcp-cost"):
    if name in servers:
        assert w_servers[name]["disabled"] is False, f"{name} must be enabled in work"
        assert w_servers[name]["pool"] is False, f"{name} must have pool=false in work"
w_perm = w.get("permission", {})
for action in ("read", "edit", "external_directory"):
    assert w_perm.get(action, {}).get(f"{work_wiki}/*") == "allow", f"missing {action} allow for work wiki"
    assert f"{personal_wiki}/*" not in w_perm.get(action, {}), f"personal wiki leaked into work {action}"

p = load_jsonc(personal_path)
p_servers = p["mcp"]["servers"]
assert "aws-pricing" not in p_servers and "gcp-cost" not in p_servers, "cloud work MCPs must not be in personal"
assert "coolify" in p_servers, "coolify must be present in personal"
assert p_servers["coolify"]["disabled"] is False, "coolify must be enabled in personal"
assert p_servers["coolify"]["pool"] is False, "coolify must have pool=false in personal"
p_perm = p.get("permission", {})
for action in ("read", "edit", "external_directory"):
    assert p_perm.get(action, {}).get(f"{personal_wiki}/*") == "allow", f"missing {action} allow for personal wiki"
    assert f"{work_wiki}/*" not in p_perm.get(action, {}), f"work wiki leaked into personal {action}"
PYEOF

# 2. Verify CloudStorage and git repo roots were NOT written to
if [ -e "$CLOUD_DIR/.opencode" ] || [ -e "$CLOUD_TASKS/.opencode" ]; then
  echo "FAIL: .opencode must never be created inside CloudStorage" >&2
  exit 1
fi
if [ -e "$GIT_ROOT/.opencode" ]; then
  echo "FAIL: .opencode must not be created inside git repo root" >&2
  exit 1
fi

# 3. Verify real OpenCode V2 parses global + context configs with zero normalization warnings
REAL_OPENCODE="$(command -v opencode)"
DEBUG_LOGS_WORK="$((cd "$WORK_ROOT/sub" && "$REAL_OPENCODE" --standalone --print-logs --log-level warn debug config) 2>&1 >/dev/null || true)"
if echo "$DEBUG_LOGS_WORK" | grep -q "configuration normalization diagnostic"; then
  echo "FAIL: OpenCode V2 emitted normalization diagnostic:" >&2
  echo "$DEBUG_LOGS_WORK" >&2
  exit 1
fi

WORK_DEBUG_OUT="$((cd "$WORK_ROOT/sub" && "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"
PERSONAL_DEBUG_OUT="$((cd "$PERSONAL_ROOT/sub" && "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"
SYMLINK_DEBUG_OUT="$((cd -L "$WORK_ROOT/tasks" && OPENCODE_CONFIG="$WORK_ROOT/.opencode/opencode.jsonc" "$REAL_OPENCODE" --standalone debug config) 2>/dev/null)"

python3 - "$WORK_DEBUG_OUT" "$PERSONAL_DEBUG_OUT" "$SYMLINK_DEBUG_OUT" "$WORK_ROOT/.opencode/opencode.jsonc" "$PERSONAL_ROOT/.opencode/opencode.jsonc" <<'PYEOF'
import sys

work_out, personal_out, symlink_out, work_cfg, personal_cfg = sys.argv[1:6]
assert work_cfg in work_out, f"expected {work_cfg} in work debug config"
assert personal_cfg in personal_out, f"expected {personal_cfg} in personal debug config"
assert work_cfg in symlink_out, f"expected {work_cfg} in symlinked work/tasks debug config"
PYEOF

# 4. Verify dot_zshrc.tmpl opencode() wrapper resolves symlinked CloudStorage path via OPENCODE_CONFIG
ZSHRC_RENDERED="$SANDBOX/zshrc"
chezmoi execute-template --override-data "$OVERRIDE_JSON" < "$ZSHRC_TMPL" > "$ZSHRC_RENDERED"

CAPTURE_FILE="$SANDBOX/wrapper_capture.txt"
cat > "$STUB_BIN/get-secret" <<'EOF'
#!/usr/bin/env bash
echo "dummy-secret"
EOF
cat > "$STUB_BIN/wiki-ctx" <<EOF
#!/usr/bin/env bash
exec python3 "$WIKI_CTX_BIN" "\$@"
EOF
cat > "$STUB_BIN/opencode" <<EOF
#!/usr/bin/env bash
printf 'OPENCODE_CONFIG=%s\nARGS=%s\n' "\${OPENCODE_CONFIG:-}" "\$*" > "$CAPTURE_FILE"
EOF
chmod +x "$STUB_BIN/get-secret" "$STUB_BIN/wiki-ctx" "$STUB_BIN/opencode"

zsh -c '
set -euo pipefail
eval "$(sed -n "/^opencode()/,/^}/p" "'"$ZSHRC_RENDERED"'")"
export PATH="'"$STUB_BIN"':$PATH"
export WIKI_CTX_CONFIG="'"$WIKI_CTX_CONFIG"'"
cd -L "'"$WORK_ROOT"'/tasks"
opencode debug config
'

grep -q "OPENCODE_CONFIG=$WORK_ROOT/.opencode/opencode.jsonc" "$CAPTURE_FILE"
grep -q "ARGS=--standalone debug config" "$CAPTURE_FILE"

# 5. Verify wiki-context V2 plugin injects context-scoped wiki instructions and fails closed outside mapped dirs
WIKI_CTX_BIN="$WIKI_CTX_BIN" node --input-type=module - "$XDG_CONFIG_HOME/opencode/plugins/wiki-context/index.js" "$WORK_ROOT/sub" "$PERSONAL_ROOT/sub" "$SANDBOX" "$WORK_WIKI" "$PERSONAL_WIKI" <<'JSEOF'
import assert from 'node:assert/strict';
import { pathToFileURL } from 'node:url';

const [pluginPath, workDir, personalDir, unmappedDir, workWiki, personalWiki] = process.argv.slice(2);
const mod = await import(pathToFileURL(pluginPath).href);
const plugin = mod.default;
assert.equal(plugin.id, 'wiki-context');

async function runSetup(dir) {
  const hooks = {};
  await plugin.setup({
    location: { directory: dir },
    session: {
      get: async () => ({ location: { directory: dir } }),
      hook: async (name, fn) => {
        hooks[name] = fn;
      }
    }
  });
  return hooks;
}

const workHooks = await runSetup(workDir);
assert.ok(workHooks.context && workHooks.compaction, 'work should register context and compaction hooks');
const workEvt = { sessionID: 'work', system: [] };
await workHooks.context(workEvt);
assert.equal(workEvt.system.length, 1);
assert.match(workEvt.system[0].text, /\[Active Context Wiki\]/);
assert.ok(workEvt.system[0].text.includes(workWiki));
assert.ok(workEvt.system[0].text.includes('search.py'));
assert.ok(!workEvt.system[0].text.includes(personalWiki));

const personalHooks = await runSetup(personalDir);
assert.ok(personalHooks.context && personalHooks.compaction, 'personal should register context and compaction hooks');
const personalEvt = { sessionID: 'personal', system: [] };
await personalHooks.compaction(personalEvt);
assert.equal(personalEvt.system.length, 1);
assert.ok(personalEvt.system[0].text.includes(personalWiki));
assert.ok(!personalEvt.system[0].text.includes(workWiki));

const unmappedHooks = await runSetup(unmappedDir);
assert.deepEqual(Object.keys(unmappedHooks), [], 'unmapped directory must fail closed without hooks');
JSEOF

echo "ALL OPENCODE V2 + CONTEXT TESTS PASSED"
