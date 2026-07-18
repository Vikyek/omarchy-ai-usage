#!/bin/bash
set -e

# omarchy-ai-usage uninstaller

LIBEXEC_DIR="$HOME/.local/libexec/ai-usage"
WAYBAR_SCRIPTS="$HOME/.config/waybar/scripts"
if [ -f "$HOME/.config/waybar/config" ]; then
    WAYBAR_CONFIG="$HOME/.config/waybar/config"
else
    WAYBAR_CONFIG="$HOME/.config/waybar/config.jsonc"
fi
WAYBAR_STYLE="$HOME/.config/waybar/style.css"
AI_CONFIG_DIR="$HOME/.config/ai-usage"
AI_CACHE_DIR="$HOME/.cache/ai-usage"

echo ""
echo "  󰧑  omarchy-ai-usage uninstaller"
echo "  ─────────────────────────────────"
echo ""

# ── Remove libexec scripts ───────────────────────────────────────────────────

if [ -d "$LIBEXEC_DIR" ]; then
    rm -rf "$LIBEXEC_DIR"
    echo "  ✓ Scripts removed ($LIBEXEC_DIR)"
fi

# ── Remove waybar wrappers ───────────────────────────────────────────────────

rm -f "$WAYBAR_SCRIPTS"/ai-usage*.sh
echo "  ✓ Waybar wrappers removed"

# ── Remove waybar module ──────────────────────────────────────────────────────

if grep -q '"custom/ai-usage"' "$WAYBAR_CONFIG" 2>/dev/null; then
    echo "  Removing module from waybar config..."
    cp "$WAYBAR_CONFIG" "${WAYBAR_CONFIG}.bak.$(date +%s)"

    tmp=$(mktemp)
    WAYBAR_CONFIG="$WAYBAR_CONFIG" OUT_FILE="$tmp" python3 -c '
import json, re, os

waybar_config = os.environ["WAYBAR_CONFIG"]
out_file = os.environ["OUT_FILE"]

with open(waybar_config, "r") as f:
    content = f.read()

clean = re.sub(r"(\"(?:\\.|[^\"\\\\])*\")|//.*$", lambda m: m.group(1) if m.group(1) else "", content, flags=re.MULTILINE)
clean = re.sub(r",(\s*[}\]])", r"\1", clean)
data = json.loads(clean)

mods = data.get("modules-right", [])
data["modules-right"] = [m for m in mods if m != "custom/ai-usage"]
data.pop("custom/ai-usage", None)

with open(out_file, "w") as f:
    json.dump(data, f, indent=2, ensure_ascii=False)
' 2>/dev/null

    if [ -s "$tmp" ]; then
        mv "$tmp" "$WAYBAR_CONFIG"
        echo "  ✓ Waybar config cleaned"
    else
        rm -f "$tmp"
        echo "  ⚠ Could not auto-clean waybar config. Remove manually."
    fi
fi

# ── Remove CSS ────────────────────────────────────────────────────────────────

if grep -q '#custom-ai-usage' "$WAYBAR_STYLE" 2>/dev/null; then
    echo "  Removing CSS styles..."
    cp "$WAYBAR_STYLE" "${WAYBAR_STYLE}.bak.$(date +%s)"
    tmp=$(mktemp)
    python3 -c "
import re

with open('$WAYBAR_STYLE', 'r') as f:
    css = f.read()

# Remove the entire AI Usage block: from comment marker to the last ai-usage rule
css = re.sub(r'/\* ===== AI Usage ===== \*/.*?#custom-ai-usage[^}]*\}', '', css, flags=re.DOTALL)

# Clean up excessive blank lines left behind
css = re.sub(r'\n{3,}', '\n\n', css)

with open('$tmp', 'w') as f:
    f.write(css)
" 2>/dev/null
    if [ -s "$tmp" ]; then
        mv "$tmp" "$WAYBAR_STYLE"
        echo "  ✓ CSS styles removed"
    else
        rm -f "$tmp"
        echo "  ⚠ Could not auto-clean CSS. Remove #custom-ai-usage rules manually."
    fi
fi

# ── Remove cache and logs ────────────────────────────────────────────────────

rm -f /tmp/ai-usage-cache-*.json
if [ -d "$AI_CACHE_DIR" ]; then
    rm -rf "$AI_CACHE_DIR"
    echo "  ✓ Cache and logs removed ($AI_CACHE_DIR)"
else
    echo "  ✓ Cache cleared"
fi

# ── Config ────────────────────────────────────────────────────────────────────

if [ -d "$AI_CONFIG_DIR" ]; then
    read -r -p "  Remove config ($AI_CONFIG_DIR)? [y/N] " answer
    if [[ "$answer" =~ ^[Yy]$ ]]; then
        rm -rf "$AI_CONFIG_DIR"
        echo "  ✓ Config removed"
    else
        echo "  ✓ Config preserved"
    fi
fi

# ── Restart waybar ────────────────────────────────────────────────────────────

echo ""
echo "  Restarting waybar..."
omarchy-restart-waybar 2>/dev/null || true
echo ""
echo "  ✓ Uninstall complete!"
echo ""
