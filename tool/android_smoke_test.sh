#!/bin/sh
# Installs an APK on the running emulator and checks that the app starts and
# stays open.   ./tool/android_smoke_test.sh <apk> <output-dir>
set -e
apk=$1 out=$2 app=com.aluneau.tension
mkdir -p "$out"
adb install "$apk"
adb logcat -c
adb shell am start -W -n $app/.MainActivity
sleep 20
adb exec-out screencap -p > "$out/home.png"
adb logcat -d > "$out/logcat.txt"
if grep -E "FATAL EXCEPTION|E/flutter|E flutter" "$out/logcat.txt"; then
  echo "The app reported an error" >&2
  exit 1
fi
adb shell pidof $app || { echo "The app is not running" >&2; exit 1; }
