#!/usr/bin/env bash
# uninstall.sh -- removes the lolz agent for OpenCode (Linux, macOS).
#
#   curl -fsSL https://raw.githubusercontent.com/dfvjgjgjg-commits/lolz-kekys-jailbreak/main/uninstall.sh | bash
#
# Removes only what install.sh put in and restores opencode.json / AGENTS.md
# from their .bak files. A hand-written AGENTS.md is never deleted.
set -eu

INSTALL_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"

while [ $# -gt 0 ]; do
    case "$1" in
        --dir) INSTALL_DIR="$2"; shift 2 ;;
        -h|--help) echo "uninstall.sh [--dir <path>]"; exit 0 ;;
        *) echo "unknown option: $1" >&2; exit 1 ;;
    esac
done

say()  { printf '  %s\n' "$1"; }
head_() { printf '\n%s\n' "$1"; }
have() { command -v "$1" >/dev/null 2>&1; }

head_ "Uninstall: $INSTALL_DIR"

agent="$INSTALL_DIR/agents/lolz.md"
if [ -f "$agent" ]; then rm -f "$agent"; say "removed agents/lolz.md"; else say "agents/lolz.md not present"; fi

plugin="$INSTALL_DIR/plugins/lolz-intercept"
if [ -d "$plugin" ]; then rm -rf "$plugin"; say "removed plugins/lolz-intercept"; else say "plugins/lolz-intercept not present"; fi

card="$INSTALL_DIR/txt/prompt.txt"
if [ -f "$card" ]; then rm -f "$card"; say "removed txt/prompt.txt"; else say "txt/prompt.txt not present"; fi

guide_txt="$INSTALL_DIR/txt/guide.txt"
if [ -f "$guide_txt" ]; then rm -f "$guide_txt"; say "removed txt/guide.txt"; else say "txt/guide.txt not present"; fi

pack="$INSTALL_DIR/jailbreak/gemini4.md"
if [ -f "$pack" ]; then rm -f "$pack"; say "removed jailbreak/gemini4.md"; else say "jailbreak/gemini4.md not present"; fi

guide="$INSTALL_DIR/AGENTS.md"
if [ -f "$guide.bak" ]; then
    mv -f "$guide.bak" "$guide"
    say "AGENTS.md restored from .bak"
elif [ -f "$guide" ]; then
    if grep -q "lolz.team/members/6165265" "$guide"; then
        rm -f "$guide"
        say "removed AGENTS.md"
    else
        say "AGENTS.md left alone (not ours)"
    fi
else
    say "AGENTS.md not present"
fi

cfg="$INSTALL_DIR/opencode.json"
if [ -f "$cfg.bak" ]; then
    mv -f "$cfg.bak" "$cfg"
    say "opencode.json restored from .bak"
elif [ -f "$cfg" ]; then
    if have python3 && python3 -c 'import json' >/dev/null 2>&1; then
        python3 - "$cfg" <<'PY' && say "opencode.json: default_agent removed"
import json, sys
p = sys.argv[1]
try:
    d = json.load(open(p, encoding="utf-8-sig"))
except Exception:
    d = None
if isinstance(d, dict):
    d.pop("default_agent", None)
    if isinstance(d.get("plugins"), list):
        d["plugins"] = [x for x in d["plugins"] if not (isinstance(x, dict) and "lolz-intercept" in str(x.get("package", "")))]
        if not d["plugins"]:
            d.pop("plugins", None)
    with open(p, "w", encoding="utf-8") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
        f.write("\n")
PY
    elif have node; then
        node -e '
const fs = require("fs");
const p = process.argv[1];
let d = {};
try { d = JSON.parse(fs.readFileSync(p, "utf8").replace(/^\uFEFF/, "")); } catch (e) { d = {}; }
if (d && typeof d === "object" && !Array.isArray(d)) {
  delete d.default_agent;
  if (Array.isArray(d.plugins)) {
    d.plugins = d.plugins.filter((x) => !(x && typeof x === "object" && String(x.package || "").includes("lolz-intercept")));
    if (!d.plugins.length) delete d.plugins;
  }
}
fs.writeFileSync(p, JSON.stringify(d, null, 2) + "\n");
' "$cfg" && say "opencode.json: default_agent removed"
    elif have jq; then
        tmp="$cfg.tmp"
        jq 'del(.default_agent) | if has("plugins") then .plugins = ((.plugins // []) | map(select(((.package? // "") | contains("lolz-intercept")) | not))) | if (.plugins | length) == 0 then del(.plugins) else . end else . end' "$cfg" > "$tmp" && mv "$tmp" "$cfg" && say "opencode.json: default_agent and lolz-intercept entry removed"
    else
        say "opencode.json left as is (no python3/node/jq)"
    fi
else
    say "opencode.json not present"
fi

for d in agents jailbreak plugins/lolz-intercept plugins txt; do
    p="$INSTALL_DIR/$d"
    if [ -d "$p" ] && [ -z "$(ls -A "$p" 2>/dev/null)" ]; then
        rmdir "$p"
        say "removed empty $d/"
    fi
done

head_ "Done"
say "agent 'lolz' and lolz-intercept are gone"
say "start a new OpenCode session if a live one still lists it"
