# shellcheck shell=bash
UPSTREAM=TecharoHQ/anubis
BRANCHES=(1)
RELEASE=2
# "Xe Iaso (Anubis Package signing 2026-12-05)", package-signing-2026-12-05.asc
# from upstream's docs/docs/developer/crypto. The previous key (833F6416...
# DF02ABFF, which signed up to 1.28.x) certifies it.
ANUBIS_KEY=6E0A732DA389BD84A94671A950DECCC1CAFDD9B6
TEST_CMD='
anubis --version | grep "^Anubis v"
anubis-robots2policy -h 2>&1 | grep -q robots.txt
test -f /usr/lib/systemd/system/anubis@.service
grep -q "^TARGET=" /etc/anubis/default.env
'
# An instance named "web" whose TARGET is its own metrics listener, so there is
# a real upstream to proxy to. Anubis refuses requests without the X-Real-IP
# header that the reverse proxy in front of it normally sets.
SERVICE_TEST='
cp /etc/anubis/default.env /etc/anubis/web.env
sed -i "s|^TARGET=.*|TARGET=http://127.0.0.1:9090|" /etc/anubis/web.env
systemctl enable --now anubis@web
curl() { command curl -fsS --retry 5 --retry-connrefused -H "X-Real-IP: 192.0.2.1" "$@"; }
# Non-browser clients are proxied to the target...
curl -A curl/8 http://127.0.0.1:8923/metrics | grep -q "^go_goroutines "
# ...browsers get the proof-of-work challenge.
curl -A "Mozilla/5.0 (X11; Linux x86_64) Firefox/140.0" http://127.0.0.1:8923/ |
  grep -q "id=\"anubis_challenge\" type=\"application/json\">{"
systemctl is-active anubis@web
'

prepare() {
  local version=$1 dir=anubis-$1-linux-$2 gnupg fpr sum
  local base=https://github.com/$UPSTREAM/releases/download/v$version
  # Since 1.29.0 the assets have no signatures of their own: DIGEST.sha256.asc
  # is the clearsigned list of their checksums. Check its signature against
  # the pinned key and only trust the checksums inside the signed body.
  download "$base/DIGEST.sha256.asc" dl/DIGEST.sha256.asc
  gnupg=$(mktemp -d)
  gpg --homedir "$gnupg" -q --import package-signing-2026-12-05.asc 2>/dev/null
  fpr=$(gpg --homedir "$gnupg" --status-fd 1 -q -o dl/DIGEST.sha256 --decrypt dl/DIGEST.sha256.asc 2>/dev/null |
    awk '$2 == "VALIDSIG" { print $NF }')
  rm -rf "$gnupg"
  [[ $fpr == "$ANUBIS_KEY" ]] || die "bad signature on DIGEST.sha256"
  download "$base/$dir.tar.gz" "dl/$dir.tar.gz"
  # BSD-style lines: SHA256 (FILE) = SUM
  sum=$(awk -v f="($dir.tar.gz)" '$1 == "SHA256" && $2 == f { print $4 }' dl/DIGEST.sha256)
  [[ -n $sum ]] || die "no checksum for $dir.tar.gz in DIGEST.sha256"
  verify_sha256 "dl/$dir.tar.gz" "$sum"
  tar -xzf "dl/$dir.tar.gz" -C dl
  install -Dm755 "dl/$dir/bin/anubis" anubis
  install -Dm755 "dl/$dir/bin/anubis-robots2policy" anubis-robots2policy
  mv "dl/$dir/README.md" "dl/$dir/doc/LICENSE" "dl/$dir/doc/botPolicies.yaml" "dl/$dir/doc/data" .
  # Unit and default instance config as shipped in upstream's own deb/rpm.
  download "https://raw.githubusercontent.com/$UPSTREAM/v$version/run/anubis@.service" anubis@.service
  download "https://raw.githubusercontent.com/$UPSTREAM/v$version/run/default.env" default.env
}
