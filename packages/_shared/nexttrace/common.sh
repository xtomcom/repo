# shellcheck shell=bash
# The three builds of NextTrace (nexttrace, nexttrace-tiny, ntr), one package
# each as in upstream's own apt repository (nxtrace/nexttrace-debs). They
# install side by side; the command has the package's name. A package.sh sets
# SUMMARY (also shown in the table on the site) and NEXTTRACE_DESC, one line
# each, and sources this file.
UPSTREAM=nxtrace/NTrace-core
BRANCHES=(1)
# ntr --version prints the credits without a version number.
TEST_CMD="$PKG_NAME --version | grep -q NextTrace
$PKG_NAME --help | grep -q \"usage: $PKG_NAME \""

prepare() {
  # Static binaries. No checksum file is published.
  local file=${PKG_NAME}_linux_$2
  download "https://github.com/$UPSTREAM/releases/download/v$1/$file" "dl/$file"
  verify_sha256 "dl/$file" "$(gh_asset_sha256 "$UPSTREAM" "v$1" "$file")"
  check_glibc "dl/$file"
  install -Dm755 "dl/$file" "$PKG_NAME"
  download "https://raw.githubusercontent.com/$UPSTREAM/v$1/LICENSE" LICENSE
  sed -i -e "s/@NAME@/$PKG_NAME/g" -e "s|@SUMMARY@|$SUMMARY|" -e "s|@DESC@|$NEXTTRACE_DESC|" nfpm.yaml
}
