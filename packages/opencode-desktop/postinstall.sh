#!/bin/sh
# deb postinst and rpm posttrans: /usr/bin/ai.opencode through
# update-alternatives (as upstream did up to 2.5), and, as upstream's own
# package does, the AppArmor profile for the browser engine the app downloads,
# on systems whose AppArmor supports it (Ubuntu 24.04 and later restrict user
# namespaces unless a profile allows them).
set -e
app=/opt/OpenCode
update-alternatives --install /usr/bin/ai.opencode ai.opencode $app/ai.opencode 100

in_chroot() { [ -x /usr/bin/ischroot ] && /usr/bin/ischroot; }

# The profile of the Electron app (up to 2.5).
old=/etc/apparmor.d/ai.opencode
if [ -f $old ]; then
  if apparmor_status --enabled >/dev/null 2>&1 && ! in_chroot; then
    apparmor_parser --remove $old >/dev/null 2>&1 || true
  fi
  rm -f $old
fi

src=$app/share/opencode/apparmor-profile
profile=/etc/apparmor.d/opencode-rune-browser-engine
if apparmor_status --enabled >/dev/null 2>&1 &&
  apparmor_parser --skip-kernel-load --debug $src >/dev/null 2>&1; then
  install -Dm644 $src $profile
  in_chroot || apparmor_parser --replace --write-cache --skip-read-cache $profile || true
fi
exit 0
