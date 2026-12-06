# restic

This package provides [restic](https://restic.net), the backup program, repackaged from the official `restic_VERSION_linux_amd64.bz2` / `restic_VERSION_linux_arm64.bz2` release builds. The binaries are not recompiled. Before packaging, we check the signature on `SHA256SUMS.asc` against restic's release key (`CF8F18F2844575973F79D4E191A6868BD3F7A907`) and then check the download against the signed checksum.

It replaces the `restic` package of Debian, Ubuntu and EPEL, which is older.

## Package contents

| Path | Description |
|---|---|
| `/usr/bin/restic` | The upstream binary |
| `/usr/share/man/man1/restic*.1.gz` | Manual pages, generated with `restic generate` |
| `/usr/share/bash-completion/completions/restic`, `/usr/share/zsh/site-functions/_restic`, `/usr/share/fish/vendor_completions.d/restic.fish` | Shell completions, generated with `restic generate` |

The HTML manual that Debian's package includes is not part of this package; it is available at [restic.readthedocs.io](https://restic.readthedocs.io).

`restic mount` needs `fusermount`. The package recommends `fuse3` (Debian, Ubuntu) or `fuse` (EL), which apt and dnf install by default.

## Updating

Update with `apt upgrade` / `dnf upgrade`. Do not use `restic self-update` for this installation. The self-updater can only be removed at build time; this package uses unmodified release binaries. When run as root, it replaces `/usr/bin/restic` with a binary not tracked by dpkg or rpm; the next package update overwrites that binary.
