# shellcheck shell=bash
# shellcheck source=../_shared/opencode/common.sh
source "$PKG_DIR/../_shared/opencode/common.sh"
# Installs the test tools, checks the files, then starts the app as a normal
# user for real, in an X server: Xvfb, or on EL10 (which has none, not even in
# EPEL) Xwayland inside a headless mutter. Passes when the window is there (EL10
# has no tool to list windows; without a display the app exits at once), the
# bundled CLI runs as the background service and the updater is off.
TEST_CMD='v=$(basename "${PKG%% *}" | grep -oE "[0-9]+\.[0-9]+\.[0-9]+" | head -n1)
if command -v apt-get >/dev/null; then
  apt-get install -y -qq xvfb xauth x11-utils desktop-file-utils procps >/dev/null
  run="xvfb-run -a"
else
  dnf install -y -q xorg-x11-server-Xvfb xorg-x11-xauth xorg-x11-utils >/dev/null 2>&1 && run="xvfb-run -a" ||
    { dnf install -y -q xwayland-run mutter dbus-daemon >/dev/null; run="dbus-run-session -- xwfb-run -c mutter --"; }
  dnf install -y -q desktop-file-utils procps-ng >/dev/null
fi
test "$(readlink -f /usr/bin/ai.opencode)" = /opt/OpenCode/ai.opencode
test "$(readlink /usr/bin/ai.opencode)" = /etc/alternatives/ai.opencode
# /usr/bin/opencode belongs to opencode-cli.
test ! -e /usr/bin/opencode
test "$(cat /opt/OpenCode/share/opencode/opencode-cli.version)" = "$v"
test "$(/opt/OpenCode/share/opencode/opencode-cli --version </dev/null)" = "opencode v$v"
ai.opencode --version | grep -qF " $v (stable)"
desktop-file-validate /usr/share/applications/ai.opencode.desktop.desktop /usr/share/applications/opencode-desktop.desktop
grep -qx "Exec=/usr/bin/ai.opencode %u" /usr/share/applications/ai.opencode.desktop.desktop
test -f /usr/share/icons/hicolor/128x128/apps/opencode.png
useradd -m octest
cat >/home/octest/run.sh <<"END"
ai.opencode >app.log 2>&1 &
window() { ! command -v xwininfo >/dev/null || xwininfo -root -tree | grep -q "\"OpenCode\""; }
for i in $(seq 90); do
  if window && grep -qs "message=\"location services booted\"" .local/share/opencode/log/opencode.log; then
    sleep 5; kill -0 $! && touch ok; break
  fi
  sleep 1
done
END
su octest -c "cd && export XDG_RUNTIME_DIR=\$(mktemp -d) && timeout 150 $run sh ./run.sh >run.log 2>&1" || true
pkill -u octest || true
cat /home/octest/run.log /home/octest/app.log >&2
test -e /home/octest/ok
grep -q "updater: off (disabled via OPENCODE_DISABLE_AUTOUPDATE)" /home/octest/app.log
sleep 2; pkill -9 -u octest || true; userdel -r octest 2>/dev/null || true'

# Upstream ships the desktop app for Linux only as .deb, .rpm and AppImage.
# We take the .deb apart and package its files ourselves.
desktop_asset() { echo "opencode-desktop-linux-$1.deb"; }

prepare() {
  local version=$1 deb root files
  command -v dpkg-deb >/dev/null || die "dpkg-deb not found"
  deb=$(desktop_asset "$2")
  fetch_asset "$version" "$deb"
  [[ $(dpkg-deb -f "dl/$deb" Package) == opencode ]] || die "$deb is not upstream's opencode package"
  [[ $(dpkg-deb -f "dl/$deb" Version) == "$version" ]] || die "$deb has version $(dpkg-deb -f "dl/$deb" Version), not $version"
  [[ $(dpkg-deb -f "dl/$deb" Architecture) == "$2" ]] || die "$deb is not for $2"
  root=dl/root
  dpkg-deb -x "dl/$deb" "$root"
  # Fail when upstream adds, moves or drops files, so a human looks at them.
  files=$(cd "$root" && find . -not -type d -not -path './usr/share/icons/hicolor/*/apps/opencode.png' | LC_ALL=C sort)
  [[ $files == "./opt/OpenCode/ai.opencode
./usr/bin/opencode
./usr/share/applications/ai.opencode.desktop.desktop
./usr/share/applications/opencode-desktop.desktop
./usr/share/doc/opencode/LICENSE
./usr/share/doc/opencode/THIRD_PARTY_NOTICES.md
./usr/share/opencode/apparmor-profile
./usr/share/opencode/opencode-cli
./usr/share/opencode/opencode-cli.version" ]] || die "$deb has other files than we package: $files"
  [[ $(cat "$root/usr/share/opencode/opencode-cli.version") == "$version" ]] ||
    die "$deb bundles CLI $(cat "$root/usr/share/opencode/opencode-cli.version"), not $version"
  check_glibc "$root/usr/bin/opencode" "$root/usr/share/opencode/opencode-cli"
  # Upstream's /usr/bin/opencode is the app, ours is the CLI (opencode-cli).
  # The app looks for its CLI in ../share/opencode, so the two move together.
  # The directory must be called share/opencode, and not be /usr/share/opencode:
  # with that the app takes any /usr/bin/opencode for itself.
  mkdir -p OpenCode/bin OpenCode/share
  mv "$root/usr/bin/opencode" OpenCode/bin/opencode
  mv "$root/usr/share/opencode" OpenCode/share/opencode
  install -m755 "$PKG_DIR/ai.opencode" OpenCode/ai.opencode
  mv "$root/usr/share/doc/opencode/LICENSE" LICENSE
  mv "$root/usr/share/doc/opencode/THIRD_PARTY_NOTICES.md" .
  mv "$root/usr/share" share
  sed -i 's|^Exec=/usr/bin/opencode |Exec=/usr/bin/ai.opencode |' share/applications/*.desktop
  [[ $(grep -hc '^Exec=/usr/bin/ai.opencode %u$' share/applications/*.desktop | tr '\n' ' ') == "1 1 " ]] ||
    die "unexpected Exec in the desktop files of $deb"
}
