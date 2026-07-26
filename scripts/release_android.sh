#!/usr/bin/env bash

# Creates a versioned Android release. By default it bumps the patch version
# and produces a Play Store-ready Android App Bundle (.aab).
#
# Usage:
#   ./scripts/release_android.sh [patch|minor|major] [appbundle|apk]
#
# Examples:
#   ./scripts/release_android.sh                 # 2.0.1+21 -> 2.0.2+22 (.aab)
#   ./scripts/release_android.sh minor           # 2.0.1+21 -> 2.1.0+22 (.aab)
#   ./scripts/release_android.sh patch apk       # produces a release .apk

set -euo pipefail

release_type="${1:-patch}"
artifact_type="${2:-appbundle}"
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
pubspec="$project_root/pubspec.yaml"

case "$release_type" in
  patch|minor|major) ;;
  *)
    echo "Release type must be patch, minor, or major." >&2
    exit 2
    ;;
esac

case "$artifact_type" in
  appbundle|apk) ;;
  *)
    echo "Artifact type must be appbundle or apk." >&2
    exit 2
    ;;
esac

current_version="$(sed -nE 's/^version: ([0-9]+\.[0-9]+\.[0-9]+\+[0-9]+)$/\1/p' "$pubspec")"
if [[ -z "$current_version" ]]; then
  echo "Expected pubspec.yaml to contain version: major.minor.patch+build." >&2
  exit 1
fi

IFS='+.' read -r major minor patch build_number <<< "$current_version"
case "$release_type" in
  major) ((major += 1)); minor=0; patch=0 ;;
  minor) ((minor += 1)); patch=0 ;;
  patch) ((patch += 1)) ;;
esac
((build_number += 1))
next_version="$major.$minor.$patch+$build_number"

restore_version() {
  perl -0pi -e "s/^version: \Q$next_version\E\$/version: $current_version/m" "$pubspec"
}

# Do not leave a consumed version behind if the release build fails.
trap restore_version ERR

perl -0pi -e "s/^version: \Q$current_version\E\$/version: $next_version/m" "$pubspec"
echo "Building Android $release_type release: $current_version -> $next_version"

cd "$project_root"
if [[ "$artifact_type" == "apk" ]]; then
  flutter build apk --release
  artifact="$project_root/build/app/outputs/flutter-apk/app-release.apk"
else
  flutter build appbundle --release
  artifact="$project_root/build/app/outputs/bundle/release/app-release.aab"
fi

release_directory="$project_root/build/releases/android"
extension="${artifact_type/appbundle/aab}"
versioned_artifact="$release_directory/fit-flex-club-v$next_version.$extension"
mkdir -p "$release_directory"
cp "$artifact" "$versioned_artifact"

trap - ERR
echo "Release built: $versioned_artifact"
echo "Version retained in pubspec.yaml: $next_version"
