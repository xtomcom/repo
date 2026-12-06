# shellcheck shell=bash
NEXTTRACE_SUMMARY='Visual route tracing tool (lightweight build)'
NEXTTRACE_DESC='Traceroute over ICMP, TCP and UDP with the AS number and location of each hop, MTR, MTU discovery and Fast Trace. Without Globalping, the DNS client, the CDN speed test and the web UI of nexttrace.'
# shellcheck source=../_shared/nexttrace/common.sh
source "$PKG_DIR/../_shared/nexttrace/common.sh"
TEST_CMD+="
nexttrace-tiny --version | grep -q \"NextTrace.*v[0-9]\""
