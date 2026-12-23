#!/bin/sh
# Starts Alibaba Cloud CLI. apt/dnf update it, so its notice about new
# versions ("aliyun upgrade") is off, and so is telemetry. Setting either
# variable to 0 beforehand leaves that feature to the CLI's own settings.
export ALIBABA_CLOUD_CLI_NO_UPDATE_NOTIFIER="${ALIBABA_CLOUD_CLI_NO_UPDATE_NOTIFIER:-1}"
export ALIBABA_CLOUD_CLI_TELEMETRY_DISABLE="${ALIBABA_CLOUD_CLI_TELEMETRY_DISABLE:-1}"
exec /usr/lib/aliyun/aliyun "$@"
