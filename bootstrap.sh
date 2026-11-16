#!/bin/bash
# Set up this config on a new machine, after cloning the repo into ~/.claude:
#   git clone git@github.com:bogderp/claude-config.git ~/.claude && ~/.claude/bootstrap.sh
# On Windows, run it from Git Bash.
set -euo pipefail
cd "$HOME/.claude"

RTK_VERSION="v1.0.1"

case "$(uname -s)" in
    MINGW* | MSYS*) OS=windows; export MSYS=winsymlinks:nativestrict ;;
    *) OS=unix ;;
esac

git config core.hooksPath .githooks

# Tools the hooks and statusline call.
if command -v brew >/dev/null; then
    brew install rtk jq gitleaks
elif [[ $OS == windows ]]; then
    for id in jqlang.jq Gitleaks.Gitleaks; do
        winget list --id "$id" -e --accept-source-agreements --disable-interactivity >/dev/null 2>&1 ||
            winget install --id "$id" -e --silent --accept-package-agreements \
                --accept-source-agreements --disable-interactivity
    done
    # rtk isn't in winget. Claude Code finds it via ~/.local/bin, which its installer puts on PATH.
    if [[ ! -x $HOME/.local/bin/rtk.exe ]]; then
        tmp=$(mktemp -d)
        curl -fsSL -o "$tmp/rtk.zip" \
            "https://github.com/rtk-ai/rtk/releases/download/$RTK_VERSION/rtk-x86_64-pc-windows-msvc.zip"
        unzip -qo "$tmp/rtk.zip" -d "$tmp/rtk"
        mkdir -p "$HOME/.local/bin"
        install -m 755 "$(find "$tmp/rtk" -name rtk.exe | head -1)" "$HOME/.local/bin/rtk.exe"
        rm -rf "$tmp"
    fi
fi

# Greptile skills (check-pr, greploop) are third-party; clone rather than vendor.
if [[ ! -d skills/greptile ]]; then
    git clone https://github.com/greptileai/skills.git skills/greptile
fi

# link NAME: skills/NAME -> skills/greptile/NAME. Windows without Developer Mode can't
# make symlinks, so fall back to a junction there.
link_skill() {
    local name=$1
    if [[ $OS == windows ]]; then
        [[ skills/$name -ef skills/greptile/$name ]] && return
        rm -rf "skills/$name"
        ln -s "greptile/$name" "skills/$name" 2>/dev/null ||
            cmd.exe //c mklink //J "$(cygpath -w "skills/$name")" "$(cygpath -w "skills/greptile/$name")" >/dev/null
    else
        ln -sfn "greptile/$name" "skills/$name"
    fi
}
link_skill check-pr
link_skill greploop

cat <<'EOF'

Done. Remaining manual steps:
  - Plugins in settings.json "enabledPlugins" install on first launch; if not, run
    `claude plugin marketplace add obra/superpowers-marketplace` and `/plugin install`.
  - Paseo skills (paseo*) are installed by the Paseo app.
  - Set CLAUDE_CONFIG_BLOCKLIST in your shell profile so the pre-commit hook
    blocks work identifiers, e.g. export CLAUDE_CONFIG_BLOCKLIST="acme|corp-internal".
EOF
