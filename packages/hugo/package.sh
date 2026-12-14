# shellcheck shell=bash
HUGO_BUILD=hugo
HUGO_OTHER=hugo-withdeploy
SUMMARY='Fast and flexible static site generator'
HUGO_DESC='Hugo builds a website from Markdown content and templates, with image processing, Sass, JavaScript bundling, multilingual sites and a development server with live reload. The hugo-withdeploy package adds the "hugo deploy" command; only one of the two can be installed.'
# shellcheck source=../_shared/hugo/common.sh
source "$PKG_DIR/../_shared/hugo/common.sh"
TEST_CMD+='
! hugo version | grep -q withdeploy'
