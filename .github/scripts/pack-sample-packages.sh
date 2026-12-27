#!/usr/bin/env bash
# Pack two sample packages with symbol packages into $RUNNER_TEMP/packages, and prepare the
# invalid package sets used by the dotnet-push-packages tests. Creates empty local folder feeds.
set -euo pipefail

work=$RUNNER_TEMP
packages=$work/packages
mkdir -p "$packages" "$work/feed-symbols" "$work/feed-no-symbols" "$work/feed-rejected"

for id in ${PACKAGE_IDS:?}; do
  project=$work/src/$id
  dotnet new classlib --name "$id" --output "$project" --no-restore
  dotnet pack "$project/$id.csproj" --nologo --output "$packages" \
    -p:Version=1.0.0 -p:IncludeSymbols=true -p:SymbolPackageFormat=snupkg
done
ls -l "$packages"

for case_name in extra-nupkg missing-snupkg extra-snupkg mismatched-snupkg; do
  cp -r "$packages" "$work/$case_name"
done

read -r first second _ <<< "$PACKAGE_IDS"
cp "$packages/$first.1.0.0.nupkg" "$work/extra-nupkg/Sample.Extra.1.0.0.nupkg"
rm "$work/missing-snupkg/$second.1.0.0.snupkg"
cp "$packages/$first.1.0.0.snupkg" "$work/extra-snupkg/Sample.Extra.1.0.0.snupkg"
mv "$work/mismatched-snupkg/$second.1.0.0.snupkg" "$work/mismatched-snupkg/$second.2.0.0.snupkg"
