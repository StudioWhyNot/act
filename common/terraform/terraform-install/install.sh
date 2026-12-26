#!/usr/bin/env bash
# Download a Terraform or OpenTofu release zip, check its SHA256 and unpack it into $RUNNER_TEMP/<tool>.
# Invoked by the terraform-install composite action.
#   TOOL           terraform or opentofu
#   TOOL_VERSION   version without the leading v
#   TOOL_SHA256    SHA256 of the zip
set -euo pipefail

case "$TOOL" in
    terraform)
        binary_name=terraform
        url="https://releases.hashicorp.com/terraform/${TOOL_VERSION}/terraform_${TOOL_VERSION}_linux_amd64.zip"
        ;;
    opentofu)
        binary_name=tofu
        url="https://github.com/opentofu/opentofu/releases/download/v${TOOL_VERSION}/tofu_${TOOL_VERSION}_linux_amd64.zip"
        ;;
    *)
        echo "Unknown tool '$TOOL'. Use terraform or opentofu." >&2
        exit 1
        ;;
esac

zip="$RUNNER_TEMP/$TOOL.zip"
directory="$RUNNER_TEMP/$TOOL"
curl -sSL --retry 3 "$url" -o "$zip"
echo "${TOOL_SHA256}  $zip" | sha256sum -c -
unzip -o "$zip" -d "$directory"
"$directory/$binary_name" version

echo "$directory" >> "$GITHUB_PATH"
echo "binary=$directory/$binary_name" >> "$GITHUB_OUTPUT"
