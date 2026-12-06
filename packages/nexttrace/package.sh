# shellcheck shell=bash
NEXTTRACE_SUMMARY='Visual route tracing tool (full build)'
NEXTTRACE_DESC='Traceroute over ICMP, TCP and UDP with the AS number and location of each hop, MTR, MTU discovery, Fast Trace, Globalping, a DNS client, a CDN speed test and a web UI.'
# shellcheck source=../_shared/nexttrace/common.sh
source "$PKG_DIR/../_shared/nexttrace/common.sh"
TEST_CMD+="
nexttrace --version | grep -q \"NextTrace.*v[0-9]\""
