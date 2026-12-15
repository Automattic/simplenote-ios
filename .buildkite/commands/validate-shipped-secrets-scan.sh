#!/bin/bash -eu

# DO NOT MERGE: validation-only, see the throwaway PR description.

echo "--- :rubygems: Setting up Gems"
install_gems

echo "--- :swift: Restoring Swift Package Manager cache"
restore_swiftpm_cache --package-resolved Simplenote.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved

.buildkite/commands/install-a8c-secrets.sh

echo "--- :hammer_and_wrench: Build for App Store Connect"
bundle exec fastlane build_for_app_store_connect

archive=build/results/Simplenote-AppStore.xcarchive.zip
ipa=build/results/Simplenote-AppStore.ipa
for artifact in "$archive" "$ipa"; do
  [[ -s "$artifact" ]] || { echo "Missing $artifact" >&2; exit 1; }
  ls -l "$artifact"
done

run_scan() {
  scan_shipped_secrets --baseline "$1" "$archive" "$ipa"
}

source "$(dirname "${BASH_SOURCE[0]}")/assert-shipped-secrets-scan.sh"
