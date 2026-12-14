# shellcheck shell=bash
HUGO_BUILD=hugo_withdeploy
HUGO_OTHER=hugo
SUMMARY='Fast and flexible static site generator (with "hugo deploy")'
HUGO_DESC='Hugo builds a website from Markdown content and templates, with image processing, Sass, JavaScript bundling, multilingual sites and a development server with live reload. This build adds the "hugo deploy" command, which uploads a site to Amazon S3, Google Cloud Storage or Azure Blob Storage; it replaces the hugo package.'
# shellcheck source=../_shared/hugo/common.sh
source "$PKG_DIR/../_shared/hugo/common.sh"
TEST_CMD+='
hugo version | grep -q "+withdeploy"
hugo deploy --help | grep -q "hugo deploy"'
