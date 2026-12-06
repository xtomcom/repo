# shellcheck shell=bash
UPSTREAM=restic/restic
BRANCHES=(0)
# The restic release key (Alexander Neumann), https://restic.net/gpg-key-alex.asc
RESTIC_KEY=CF8F18F2844575973F79D4E191A6868BD3F7A907
TEST_CMD='restic version | grep -q "^restic [0-9]"
# Minimal Ubuntu images drop /usr/share/man at unpack, so check the file list.
files=$(dpkg -L restic 2>/dev/null || rpm -ql restic)
grep -qx /usr/share/man/man1/restic.1.gz <<<"$files"
grep -qx /usr/share/man/man1/restic-backup.1.gz <<<"$files"
test -f /usr/share/bash-completion/completions/restic
test -f /usr/share/zsh/site-functions/_restic
test -f /usr/share/fish/vendor_completions.d/restic.fish
# The recommended FUSE package, for restic mount.
command -v fusermount
# Back up, check and restore with a local repository.
export RESTIC_REPOSITORY=/tmp/repo RESTIC_PASSWORD=test
mkdir -p /tmp/src && echo hello >/tmp/src/a && head -c 1000000 /dev/urandom >/tmp/src/b
restic init
restic backup /tmp/src
restic check
restic snapshots --json | grep -q "\"/tmp/src\""
restic restore latest --target /tmp/out
# (cmp and diff are missing from the Rocky image.)
test "$(cd /tmp/src && sha256sum a b)" = "$(cd /tmp/out/tmp/src && sha256sum a b)"'

prepare() {
  local version=$1 base=https://github.com/$UPSTREAM/releases/download/v$1 file gnupg fpr host bin
  file=restic_${version}_linux_$2
  # SHA256SUMS has a detached signature: check it against the pinned key.
  download "$base/SHA256SUMS" dl/SHA256SUMS
  download "$base/SHA256SUMS.asc" dl/SHA256SUMS.asc
  download https://restic.net/gpg-key-alex.asc dl/key.asc
  gnupg=$(mktemp -d)
  gpg --homedir "$gnupg" -q --import dl/key.asc 2>/dev/null
  fpr=$(gpg --homedir "$gnupg" --status-fd 1 -q --verify dl/SHA256SUMS.asc dl/SHA256SUMS 2>/dev/null |
    awk '$2 == "VALIDSIG" { print $NF }')
  rm -rf "$gnupg"
  [[ $fpr == "$RESTIC_KEY" ]] || die "bad signature on SHA256SUMS"

  # Static binaries, one bzip2 file each.
  download "$base/$file.bz2" "dl/$file.bz2"
  verify_sums dl/SHA256SUMS "dl/$file.bz2"
  bunzip2 -k "dl/$file.bz2"
  check_glibc "dl/$file"
  install -Dm755 "dl/$file" restic
  download "https://raw.githubusercontent.com/$UPSTREAM/v$version/LICENSE" LICENSE

  # Manual pages and shell completions come from the binary itself; use one
  # the build host can run.
  host=$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/')
  bin=dl/restic_${version}_linux_$host
  if [[ $host != "$2" ]]; then
    download "$base/${bin#dl/}.bz2" "$bin.bz2"
    verify_sums dl/SHA256SUMS "$bin.bz2"
    bunzip2 -k "$bin.bz2"
  fi
  chmod +x "$bin"
  mkdir man
  "$bin" generate --man man --bash-completion restic.bash --zsh-completion restic.zsh \
    --fish-completion restic.fish >/dev/null
  gzip -9n man/*.1
}
