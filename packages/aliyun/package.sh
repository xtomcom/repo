# shellcheck shell=bash
UPSTREAM=aliyun/aliyun-cli
BRANCHES=(3)
TEST_CMD='
test "$(aliyun version)" = "$(alibabacloud version)"
aliyun version | grep -Eq "^3\.[0-9]+\.[0-9]+$"
aliyun --help | grep -q "Alibaba Cloud Command Line Interface"
# Completion, as bash calls it for both names.
COMP_LINE="aliyun confi" COMP_POINT=12 aliyun | grep -qx configure
COMP_LINE="alibabacloud confi" COMP_POINT=18 alibabacloud | grep -qx configure
if command -v dpkg >/dev/null; then dpkg -L aliyun; else rpm -ql aliyun; fi > /tmp/files
grep -q /usr/share/bash-completion/completions/aliyun /tmp/files
grep -q /usr/share/bash-completion/completions/alibabacloud /tmp/files
# apt/dnf update it: the notice about new versions is off unless the user asks for it.
grep -q ALIBABA_CLOUD_CLI_NO_UPDATE_NOTIFIER /usr/bin/aliyun
test ! -e "$HOME/.aliyun/update-notifier-cache"
# Telemetry is off too, and a user can turn it back on.
aliyun configure telemetry show | grep -q "\"environment_disabled\": true"
test ! -e "$HOME/.aliyun/telemetry-cache"
ALIBABA_CLOUD_CLI_TELEMETRY_DISABLE=0 aliyun configure telemetry show | grep -q "\"environment_disabled\": false"
'

prepare() {
  local version=$1 file base
  file=aliyun-cli-linux-$version-$2.tgz
  base=https://github.com/$UPSTREAM/releases/download/v$version
  download "$base/SHASUMS256.txt" dl/SHASUMS256.txt
  download "$base/$file" "dl/$file"
  verify_sums dl/SHASUMS256.txt "dl/$file"
  # The archive holds the program and nothing else.
  [[ $(tar -tzf "dl/$file") == aliyun ]] || die "unexpected files in $file"
  tar -xzf "dl/$file" aliyun
  download "https://raw.githubusercontent.com/$UPSTREAM/v$version/LICENSE" LICENSE
}
