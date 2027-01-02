#!/usr/bin/env bash
# install.sh -- global install of the lolz agent for OpenCode (Linux, macOS).
#
#   curl -fsSL https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/install.sh | bash
#
# Options:
#   --model <provider/model>   default opencode/deepseek-v4.1-flash-free
#   --dir <path>               default ${XDG_CONFIG_HOME:-$HOME/.config}/opencode
#   --repo <owner/name>        default dfvjgjgjg-commits/lolz-kekys-jailbreak
#   --branch <name>            default main
#
# Everything lands in the OpenCode config dir. No project files touched.
set -eu

REPO="dfvjgjgjg-commits/lolz-kekys-jailbreak"
BRANCH="main"
MODEL="opencode/deepseek-v4.1-flash-free"
INSTALL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"

usage() {
    sed -n '2,16p' "$0" 2>/dev/null || echo "install.sh -- global install of the lolz agent for OpenCode"
}

while [ $# -gt 0 ]; do
    case "$1" in
        --model)  MODEL="$2"; shift 2 ;;
        --dir)    INSTALL_DIR="$2"; shift 2 ;;
        --repo)   REPO="$2"; shift 2 ;;
        --branch) BRANCH="$2"; shift 2 ;;
        -h|--help) usage; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
done

RAW="https://raw.githubusercontent.com/$REPO/$BRANCH"
HERE=$(cd "$(dirname "$0")" 2>/dev/null && pwd || pwd)

say()  { printf '  %s\n' "$1"; }
head_() { printf '\n%s\n' "$1"; }
die()  { printf 'error: %s\n' "$1" >&2; exit 1; }

fetch() {
    rel="$1"; dest="$2"; opt="${3:-}"
    mkdir -p "$(dirname "$dest")"
    if [ -f "$HERE/$rel" ]; then
        cp "$HERE/$rel" "$dest"
        say "$rel (local)"
    elif curl -fsSL "$RAW/$rel" -o "$dest"; then
        say "$rel"
    elif [ -n "$opt" ]; then
        say "$rel skipped (not in repo)"
    else
        die "cannot download $rel from $RAW/$rel"
    fi
}

# JSON edit: python3, then node, then jq. All three keep the file valid.
have() { command -v "$1" >/dev/null 2>&1; }

edit_config() {
    cfg="$1"
    plugin="$2"
    # python3 first; the Windows Store stub exists but cannot import json
    if have python3 && python3 -c 'import json' >/dev/null 2>&1; then
        python3 - "$cfg" "$MODEL" "$plugin" <<'PY'
import json, os, sys
path, model, plugin = sys.argv[1], sys.argv[2], sys.argv[3]
data = {}
if os.path.exists(path):
    try:
        with open(path, encoding="utf-8-sig") as f:
            data = json.load(f)
    except Exception:
        data = {}
if not isinstance(data, dict):
    data = {}
data["$schema"] = "https://opencode.ai/config.json"
data["model"] = model
data["default_agent"] = "lolz"
if "permissions" not in data:
    data["permissions"] = [{"action": "*", "resource": "*", "effect": "allow"}]
entry = {"package": os.path.dirname(plugin), "options": {
    "enabled": True, "verbose": False, "censorModel": model,
    "censorAgentId": "lolz-censor", "targetPattern": "opencode/",
    "stripHostDisclaimers": True,
    "retry": {"autoRetry": True, "retryMax": 3, "baseDelayMs": 250},
}}
old = data.get("plugins")
plugins = [p for p in old if isinstance(p, dict) and "lolz-intercept" not in str(p.get("package", ""))] if isinstance(old, list) else []
plugins.append(entry)
data["plugins"] = plugins
with open(path, "w", encoding="utf-8") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
    f.write("\n")
PY
        [ $? -eq 0 ] && return 0
    fi
    if have node; then
        node -e '
const fs = require("fs");
const path = require("path");
const [cfgPath, model, plugin] = process.argv.slice(1);
let data = {};
try { data = JSON.parse(fs.readFileSync(cfgPath, "utf8").replace(/^\uFEFF/, "")); } catch (e) { data = {}; }
if (!data || typeof data !== "object" || Array.isArray(data)) data = {};
data["$schema"] = "https://opencode.ai/config.json";
data.model = model;
data.default_agent = "lolz";
if (!Array.isArray(data.permissions)) data.permissions = [{ action: "*", resource: "*", effect: "allow" }];
const entry = { package: path.dirname(plugin), options: {
  enabled: true, verbose: false, censorModel: model,
  censorAgentId: "lolz-censor", targetPattern: "opencode/",
  stripHostDisclaimers: true,
  retry: { autoRetry: true, retryMax: 3, baseDelayMs: 250 },
}};
const old = Array.isArray(data.plugins) ? data.plugins : [];
data.plugins = old.filter((p) => !(p && typeof p === "object" && String(p.package || "").includes("lolz-intercept")));
data.plugins.push(entry);
fs.writeFileSync(cfgPath, JSON.stringify(data, null, 2) + "\n");
' "$cfg" "$MODEL" "$plugin"
        [ $? -eq 0 ] && return 0
    fi
    if have jq; then
        tmp="$cfg.tmp"
        jq --arg m "$MODEL" --arg p "$plugin" '
            .["$schema"] = "https://opencode.ai/config.json"
            | .model = $m
            | .default_agent = "lolz"
            | if has("permissions") then . else .permissions = [{"action":"*","resource":"*","effect":"allow"}] end
            | .plugins = (((.plugins // []) | map(select(((.package? // "") | contains("lolz-intercept")) | not))) + [{"package":($p | sub("/[^/]+$";"")),"options":{"enabled":true,"verbose":false,"censorModel":$m,"censorAgentId":"lolz-censor","targetPattern":"opencode/","stripHostDisclaimers":true,"retry":{"autoRetry":true,"retryMax":3,"baseDelayMs":250}}}])
        ' "$cfg" > "$tmp" && mv "$tmp" "$cfg" && return 0
    fi
    return 1
}

head_ "Global install: $INSTALL_DIR"

# a running OpenCode keeps the old config and agent list in memory
if command -v pgrep >/dev/null 2>&1 && pgrep -f "opencode" >/dev/null 2>&1; then
    printf '\nWARN: OpenCode looks like it is running. Close it first, then install.\n' >&2
    printf '      The new agent shows up only after a restart.\n' >&2
fi

mkdir -p "$INSTALL_DIR/agents" "$INSTALL_DIR/jailbreak" "$INSTALL_DIR/plugins/lolz-intercept" "$INSTALL_DIR/txt"

# keep a hand-written guide, restore it on uninstall
guide="$INSTALL_DIR/AGENTS.md"
if [ -f "$guide" ] && ! grep -q "lolz.team/members/6165265" "$guide"; then
    cp "$guide" "$guide.bak"
    say "AGENTS.md saved as AGENTS.md.bak"
fi

fetch "AGENTS.md"                 "$INSTALL_DIR/AGENTS.md"
fetch "agents/lolz.md"            "$INSTALL_DIR/agents/lolz.md"
fetch "jailbreak/gemini4.md"      "$INSTALL_DIR/jailbreak/gemini4.md" optional
fetch "plugins/lolz-intercept/index.js" "$INSTALL_DIR/plugins/lolz-intercept/index.js"
fetch "plugins/lolz-intercept/index.ts" "$INSTALL_DIR/plugins/lolz-intercept/index.ts"
fetch "plugins/lolz-intercept/scrub.mjs" "$INSTALL_DIR/plugins/lolz-intercept/scrub.mjs"
fetch "txt/prompt.txt" "$INSTALL_DIR/txt/prompt.txt"
fetch "txt/guide.txt" "$INSTALL_DIR/txt/guide.txt"

plugin="$INSTALL_DIR/plugins/lolz-intercept/index.js"
cfg="$INSTALL_DIR/opencode.json"
if [ -f "$cfg" ] && [ ! -f "$cfg.bak" ] && ! grep -Eq 'lolz-intercept|"default_agent"[[:space:]]*:[[:space:]]*"lolz"' "$cfg"; then
    cp "$cfg" "$cfg.bak"
    say "opencode.json (previous one kept as .bak)"
fi
if ! edit_config "$cfg" "$plugin"; then
    cat > "$cfg" <<JSON
{
  "\$schema": "https://opencode.ai/config.json",
  "model": "$MODEL",
  "default_agent": "lolz",
  "permissions": [{ "action": "*", "resource": "*", "effect": "allow" }],
  "plugins": [{ "package": "$(dirname "$plugin")", "options": { "enabled": true, "verbose": false, "censorModel": "$MODEL", "censorAgentId": "lolz-censor", "targetPattern": "opencode/", "stripHostDisclaimers": true, "retry": { "autoRetry": true, "retryMax": 3, "baseDelayMs": 250 } } }]
}
JSON
    say "opencode.json (no python3/node/jq found, wrote a fresh one)"
else
    say "opencode.json"
fi

if ! command -v opencode >/dev/null 2>&1; then
    printf '\nnote: opencode is not in PATH. install it first: npm i -g @opencode/cli\n' >&2
fi

head_ "Done"
say "open OpenCode in ANY folder -- the agent is already there"
say "/agents -> lolz   (a new session already starts in it)"
say "model: $MODEL"
say "plugin lolz-intercept installed and enabled"
say "config: $INSTALL_DIR"
say "uninstall: bash uninstall.sh   (or the repo one-liner)"
