#!/bin/sh
# Draws the README and store screenshots, using any iPhone simulator.
#   ./tool/screenshots.sh <simulator-udid> <photo-of-the-monitor.jpeg>
# The app on that simulator is replaced by the screenshot build.
set -e
cd "$(dirname "$0")/.."
sim=$1 photo=$2 app=com.aluneau.tension
xcrun simctl boot "$sim" 2>/dev/null || true
xcrun simctl bootstatus "$sim" >/dev/null
flutter build ios --simulator --debug -t integration_test/screenshots.dart
xcrun simctl install "$sim" build/ios/iphonesimulator/Runner.app
docs=$(xcrun simctl get_app_container "$sim" $app data)/Documents
rm -f "$docs"/shot-*.png "$docs/shots-done"
cp "$photo" "$docs/monitor.jpeg"
xcrun simctl launch --terminate-running-process "$sim" $app
tries=0
until [ -f "$docs/shots-done" ]; do
  tries=$((tries + 1))
  [ $tries -lt 120 ] || { echo "No screenshots after 2 minutes" >&2; exit 1; }
  sleep 1
done
mkdir -p docs/screenshots
for f in "$docs"/shot-*.png; do
  name=$(basename "$f")
  mv "$f" "docs/screenshots/${name#shot-}"
done
rm "$docs/shots-done" "$docs/monitor.jpeg"
xcrun simctl terminate "$sim" $app
