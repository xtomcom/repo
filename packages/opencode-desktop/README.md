# opencode-desktop

This package provides the [OpenCode](https://opencode.ai) desktop application, repackaged from upstream's `opencode-desktop-linux-amd64.deb` / `-arm64.deb` release builds. The binaries are not recompiled. Upstream publishes no plain Linux tarball of the app, only `.deb`, `.rpm` and AppImage. We check the `.deb` against the SHA-256 digest GitHub records for the release asset, unpack it and build our own `.deb` and `.rpm` from its files. The package tracks v2, as does `opencode-cli`. Since 2.6.0 the app is a native program; up to 2.5 it was an Electron app.

## Package contents

| Path | Description |
|---|---|
| `/opt/OpenCode/bin/opencode` | The upstream application, `/usr/bin/opencode` in upstream's package. That path belongs to `opencode-cli` here. |
| `/opt/OpenCode/share/opencode` | Its own copy of the CLI, which the app runs as its background server, and the AppArmor profile (`/usr/share/opencode` in upstream's package) |
| `/opt/OpenCode/ai.opencode` | Script that starts the app with its updater off (see [Updating](#updating)) |
| `/usr/bin/ai.opencode` | Starts the app. An `update-alternatives` link (group `ai.opencode`), as upstream's package set it up until 2.5. |
| `/usr/share/applications/ai.opencode.desktop.desktop`, `opencode-desktop.desktop` | Upstream menu entries, changed to start `/usr/bin/ai.opencode`. The first also handles `opencode://` links; the second is hidden and keeps old pins working. |
| `/usr/share/icons/hicolor/*/apps/opencode.png` | Icons |

On systems whose AppArmor understands upstream's profile (Ubuntu 24.04 and later restrict user namespaces unless a profile allows them), the package follows upstream and copies it to `/etc/apparmor.d/opencode-rune-browser-engine` and loads it. It is for the browser engine the app downloads. Removing the package removes and unloads it. Upgrading from 2.5 removes the old profile, `/etc/apparmor.d/ai.opencode`.

The package retains upstream dependencies and adds `libxkbcommon-x11-0` (`libxkbcommon-x11` on EL), which upstream leaves out: without it the app does not start on X11. It recommends the Vulkan loader (without Vulkan the app draws on the CPU) and `xdg-utils`.

Unless `browser` is disabled in its settings, the app downloads a browser engine (about 134–186 MB) to `~/.local/state/co.anomaly.opencode` after its first start, as upstream does. It is not part of the package.

## Updating

Update with `apt upgrade` / `dnf upgrade`.

The app has a built-in updater. `/usr/bin/ai.opencode` sets `OPENCODE_DISABLE_AUTOUPDATE=1`, upstream's setting to turn it off, unless you have set that variable yourself; the app then logs *"updater: off (disabled via OPENCODE_DISABLE_AUTOUPDATE)"*. The test checks that line. The variable also reaches the bundled CLI and the terminals inside the app.

## Coexistence with opencode-cli

`opencode-desktop` and `opencode-cli` share no files and can be installed together. The app does not use `/usr/bin/opencode` (the CLI); it runs its bundled copy of the CLI of the same version. The first time a user starts a new version, the app copies that binary (about 250 MB) to `~/.local/share/rune-opencode.stable/cli/<version>-<arch>-<hash>/`, as upstream does. Like the CLI, it keeps sessions and settings in `~/.config/opencode` and `~/.local/share/opencode`, and the app's own data in `~/.local/share/rune-opencode.stable`.

Upstream's own package of the app has its program at `/usr/bin/opencode` since 2.6.0, so it cannot be installed next to `opencode-cli`.

## Switching from upstream's package

Upstream's `.deb` and `.rpm` of the app are named `opencode`, without an epoch. `opencode-desktop` replaces them:

- **deb:** `Conflicts` and `Replaces: opencode (<< 1:0~)`. `apt install opencode-desktop` removes upstream's `opencode` and installs ours. Installing upstream's `.deb` again removes ours the same way.
- **rpm:** `Obsoletes: opencode < 1:0`. `dnf install opencode-desktop` replaces upstream's package, as does `dnf upgrade` once this repository is enabled.

`opencode-cli` provides `opencode` with epoch 1 (`opencode (= 1:VERSION-RELEASE)`), so these rules do not affect it. `apt install opencode` / `dnf install opencode` without upstream's package installs `opencode-cli`.

## Testing

`TEST_CMD` checks the files, the `ai.opencode` alternative, the bundled CLI's version and the `.desktop` files (`desktop-file-validate`). It then starts the app as a normal user and waits until its window is there, the bundled CLI runs as the background service and the updater is off. Debian, Ubuntu and EL9 run it under Xvfb. Xvfb is unavailable on EL10, including EPEL, so the test uses Xwayland in a headless mutter there, and checks that the app keeps running instead of looking for the window. The test does not test UI interactions or the browser engine.

Switching from upstream's 2.6.1 package, upgrading from our 2.5.1 and installing next to `opencode-cli` were tested manually in debian:13 and rockylinux:10.
