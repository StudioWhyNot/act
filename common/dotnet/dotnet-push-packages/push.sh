#!/usr/bin/env bash
# Push an expected set of NuGet packages with the runner's dotnet CLI.
# Invoked by the dotnet-push-packages composite action.
#   PACKAGE_DIRECTORY  directory holding the .nupkg files (and .snupkg files when symbols are included)
#   PACKAGE_IDS        expected package ids, separated by spaces
#   SOURCE_URL         NuGet source URL or folder feed
#   INCLUDE_SYMBOLS    true to push the matching .snupkg files, false to skip symbol packages
#   NUGET_API_KEY      API key for the source, read by dotnet nuget push from the environment
set -euo pipefail

package_dir=${PACKAGE_DIRECTORY:?}
source_url=${SOURCE_URL:?}
include_symbols=${INCLUDE_SYMBOLS:?}
: "${NUGET_API_KEY:?}"
read -r -a expected_ids <<< "${PACKAGE_IDS:?}"

if [ "${#expected_ids[@]}" -eq 0 ]; then
  echo "::error::PACKAGE_IDS must not be empty"
  exit 1
fi

case "$include_symbols" in
  true | false) ;;
  *)
    echo "::error::includeSymbols must be true or false, got '$include_symbols'"
    exit 1
    ;;
esac

if [ ! -d "$package_dir" ]; then
  echo "::error::Package directory $package_dir does not exist"
  exit 1
fi

shopt -s nullglob
all_nupkgs=("$package_dir"/*.nupkg)
if [ "${#all_nupkgs[@]}" -ne "${#expected_ids[@]}" ]; then
  echo "::error::Expected ${#expected_ids[@]} .nupkg files in $package_dir, found ${#all_nupkgs[@]}: ${all_nupkgs[*]}"
  exit 1
fi

if [ "$include_symbols" = true ]; then
  all_snupkgs=("$package_dir"/*.snupkg)
  if [ "${#all_snupkgs[@]}" -ne "${#expected_ids[@]}" ]; then
    echo "::error::Expected ${#expected_ids[@]} .snupkg files in $package_dir, found ${#all_snupkgs[@]}: ${all_snupkgs[*]}"
    exit 1
  fi
fi

find_one() {
  local id=$1 extension=$2
  local escaped_id=${id//./\\.}
  local matches
  matches=$(find "$package_dir" -maxdepth 1 -regextype posix-extended -regex ".*/$escaped_id\\.[0-9]+\\.[^/]*\\.$extension")
  if [ "$(grep -c . <<< "$matches" || true)" -ne 1 ]; then
    echo "::error::Expected one $id .$extension in $package_dir, found: $matches" >&2
    return 1
  fi
  printf '%s\n' "$matches"
}

to_push=()
for id in "${expected_ids[@]}"; do
  nupkg=$(find_one "$id" nupkg)
  if [ "$include_symbols" = true ]; then
    snupkg=$(find_one "$id" snupkg)
    if [ "$(basename "$nupkg" .nupkg)" != "$(basename "$snupkg" .snupkg)" ]; then
      echo "::error::$(basename "$snupkg") does not match $(basename "$nupkg")"
      exit 1
    fi
  fi
  to_push+=("$nupkg")
done

symbol_options=()
if [ "$include_symbols" = false ]; then
  symbol_options=(--no-symbols)
fi

for package in "${to_push[@]}"; do
  dotnet nuget push "$package" \
    --source "$source_url" \
    --skip-duplicate \
    "${symbol_options[@]}"
done
