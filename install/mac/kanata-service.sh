#!/usr/bin/env bash
# Run kanata as a boot service for one keyboard, steps 3, 4 and 6 of
# https://github.com/jtroo/kanata/blob/main/docs/setup-macos.md
#
# Usage: kanata-service.sh <keyboard>, the name of a file in home/shared/.config/kanata without .kbd
# Run once per keyboard and Mac, and again after `brew upgrade kanata`.
#
# Load a changed config: sudo launchctl kickstart -k system/dev.kanata.<keyboard>   (no password)
# Log:                   /var/log/kanata-<keyboard>.log

set -euo pipefail

KEYBOARD="${1:?usage: kanata-service.sh <keyboard>}"
LABEL="dev.kanata.$KEYBOARD"
LOG="/var/log/kanata-$KEYBOARD.log"
CONFIG="$HOME/repos/nikbrunner/dots/home/shared/.config/kanata/$KEYBOARD.kbd"
# Root-owned copy: Homebrew's binary is writable without sudo, and this one runs as root
BIN=/usr/local/bin/kanata
PLIST="/Library/LaunchDaemons/$LABEL.plist"
SUDOERS="/etc/sudoers.d/kanata-$KEYBOARD"

BREW_BIN="$(brew --prefix)/bin/kanata"
"$BREW_BIN" --check --cfg "$CONFIG"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

cat >"$TMP/plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$BIN</string>
        <string>--no-wait</string>
        <string>--cfg</string>
        <string>$CONFIG</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
    <key>KeepAlive</key>
    <dict>
        <key>SuccessfulExit</key>
        <false/>
    </dict>
    <key>StandardOutPath</key>
    <string>$LOG</string>
    <key>StandardErrorPath</key>
    <string>$LOG</string>
</dict>
</plist>
EOF
plutil -lint "$TMP/plist"

echo "$USER ALL=(root) NOPASSWD: /bin/launchctl kickstart -k system/$LABEL" >"$TMP/sudoers"
visudo -cf "$TMP/sudoers"

if ! cmp -s "$BREW_BIN" "$BIN"; then
    sudo install -o root -g wheel -m 755 "$BREW_BIN" "$BIN"
    "$BIN" --macos-request-permissions || true
fi
sudo install -o root -g wheel -m 644 "$TMP/plist" "$PLIST"
sudo install -o root -g wheel -m 440 "$TMP/sudoers" "$SUDOERS"

sudo launchctl bootout "system/$LABEL" 2>/dev/null || true
while launchctl print "system/$LABEL" >/dev/null 2>&1; do sleep 0.2; done
sudo launchctl bootstrap system "$PLIST"

echo "$LABEL is installed. kanata needs $BIN switched on under"
echo "System Settings > Privacy & Security > Input Monitoring and Accessibility."
