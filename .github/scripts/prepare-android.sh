#!/usr/bin/env bash
# Runs in an ephemeral Ubuntu GitHub runner without signing secrets.
set -euo pipefail
: "${RUNNER_TEMP:?}" "${JAVA_HOME_17_X64:?}" "${ANDROID_HOME:?}"

if ! [[ ${HIGHEST_CODE:-} =~ ^(0|[1-9][0-9]{0,9})$ ]] || (( HIGHEST_CODE >= 2100000000 )); then
  echo "::error::Enter the highest Play version code as a whole number from 0 through 2099999999."
  exit 1
fi
code=$((HIGHEST_CODE + 1))
echo "BRICK_CODE=$code" >> "$GITHUB_ENV"
echo "Building com.almondapps.brick with version code $code at $(git rev-parse HEAD)"

export JAVA_HOME="$JAVA_HOME_17_X64"
export PATH="$JAVA_HOME/bin:$RUNNER_TEMP/flutter/bin:$PATH"
echo "JAVA_HOME=$JAVA_HOME" >> "$GITHUB_ENV"
printf '%s\n' "$JAVA_HOME/bin" "$RUNNER_TEMP/flutter/bin" >> "$GITHUB_PATH"

# Use the exact SDK that resolved this pubspec.lock. Verify before unpacking.
cd "$RUNNER_TEMP"
curl --fail --silent --show-error --location --retry 3 -o flutter.tar.xz \
  https://storage.googleapis.com/flutter_infra_release/releases/stable/linux/flutter_linux_3.44.9-stable.tar.xz
echo "a9120fa4a01048bdef438ddc3a2d4b7389662ea98a95db86eeaf10382bc4efcb  flutter.tar.xz" | sha256sum --check
tar -xf flutter.tar.xz
rm flutter.tar.xz
curl --fail --silent --show-error --location --retry 3 -o bundletool.jar \
  https://github.com/google/bundletool/releases/download/1.18.3/bundletool-all-1.18.3.jar
echo "a099cfa1543f55593bc2ed16a70a7c67fe54b1747bb7301f37fdfd6d91028e29  bundletool.jar" | sha256sum --check

cd "$GITHUB_WORKSPACE"
"$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager" --install \
  'platforms;android-36' 'build-tools;35.0.0' 'build-tools;36.0.0' \
  'ndk;28.2.13676358' 'cmake;3.22.1'
flutter config --jdk-dir "$JAVA_HOME"
flutter pub get --enforce-lockfile
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
