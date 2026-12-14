# shellcheck shell=bash
# The two builds of Hugo: hugo, and hugo-withdeploy with the "hugo deploy"
# command (S3, Google Cloud Storage, Azure). Both install /usr/bin/hugo, so
# only one of them can be installed. Upstream's "extended" build is the same
# file as the standard one. A package.sh sets HUGO_BUILD (the prefix of
# upstream's file names), HUGO_OTHER (the other package), SUMMARY (also shown
# in the table on the site) and HUGO_DESC, one line each, and sources this file.
UPSTREAM=gohugoio/hugo
BRANCHES=(0)
TEST_CMD='hugo version | grep -q "^hugo v[0-9]"
# Minimal Ubuntu images drop /usr/share/man at unpack, so check the file list.
files=$(dpkg -L '"$PKG_NAME"' 2>/dev/null || rpm -ql '"$PKG_NAME"')
grep -qx /usr/share/man/man1/hugo.1.gz <<<"$files"
grep -qx /usr/share/man/man1/hugo-build.1.gz <<<"$files"
test -f /usr/share/bash-completion/completions/hugo
test -f /usr/share/zsh/site-functions/_hugo
test -f /usr/share/fish/vendor_completions.d/hugo.fish
# Build a small site: a template, a Markdown page and a resized image.
hugo new project /tmp/site >/dev/null
cd /tmp/site
mkdir -p layouts content assets
printf "%s" "iVBORw0KGgoAAAANSUhEUgAAAAIAAAACCAIAAAD91JpzAAAAEElEQVR42mP4z8AARAwQCgAf7gP9Y167WwAAAABJRU5ErkJggg==" | base64 -d >assets/a.png
echo "<html><body>{{ range site.RegularPages }}<a href=\"{{ .RelPermalink }}\">{{ .Title }}</a>{{ end }}{{ with resources.Get \"a.png\" }}{{ (.Resize \"1x webp\").RelPermalink }}{{ end }}</body></html>" >layouts/home.html
echo "<html><body><h1>{{ .Title }}</h1>{{ .Content }}</body></html>" >layouts/page.html
printf "%s\n" "---" "title: Hello" "---" "Some **bold** text." >content/hello.md
hugo --quiet
grep -q "<a href=\"/hello/\">Hello</a>" public/index.html
grep -q "\.webp" public/index.html
grep -q "<strong>bold</strong>" public/hello/index.html'

prepare() {
  local version=$1 base=https://github.com/$UPSTREAM/releases/download/v$1 sums host tar
  sums=hugo_${version}_checksums.txt
  download "$base/$sums" "dl/$sums"
  # Static binaries.
  tar=${HUGO_BUILD}_${version}_linux-$2.tar.gz
  download "$base/$tar" "dl/$tar"
  verify_sums "dl/$sums" "dl/$tar"
  tar -xzf "dl/$tar" hugo LICENSE
  check_glibc hugo

  # Manual pages and shell completions come from the binary itself; use one
  # the build host can run.
  host=$(uname -m | sed 's/x86_64/amd64/; s/aarch64/arm64/')
  mkdir host man
  if [[ $host == "$2" ]]; then
    cp hugo host/hugo
  else
    tar=${HUGO_BUILD}_${version}_linux-$host.tar.gz
    download "$base/$tar" "dl/$tar"
    verify_sums "dl/$sums" "dl/$tar"
    tar -xzf "dl/$tar" -C host hugo
  fi
  host/hugo gen man --dir man >/dev/null
  gzip -9n man/*.1
  host/hugo completion bash >hugo.bash
  host/hugo completion zsh >hugo.zsh
  host/hugo completion fish >hugo.fish
  rm -r host

  sed -i -e "s/@NAME@/$PKG_NAME/g" -e "s/@OTHER@/$HUGO_OTHER/g" -e "s|@SUMMARY@|$SUMMARY|" \
    -e "s|@DESC@|$HUGO_DESC|" nfpm.yaml
}
