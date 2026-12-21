#!/bin/bash
# Installs each APK, opens it, waits, and saves logcat + a screenshot. Runs inside the emulator job.
mkdir -p /tmp/logs
for a in published debug release; do
  f=$GITHUB_WORKSPACE/apks/$a.apk; [ -s "$f" ] || { echo "no $a" > /tmp/logs/$a.txt; continue; }
  adb uninstall com.meowjong >/dev/null 2>&1
  adb install -r "$f" > /tmp/logs/$a-install.txt 2>&1
  adb logcat -c
  adb shell am start -W -n com.meowjong/.MainActivity >> /tmp/logs/$a-install.txt 2>&1
  sleep 30
  adb shell wm size >> /tmp/logs/$a-install.txt
  W=$(adb shell wm size | grep -oE '[0-9]+x[0-9]+' | tail -1); X=$(( ${W%x*} / 2 )); Y=$(( ${W#*x} / 2 ))
  adb shell input tap $X $Y; sleep 5
  adb shell input tap $X $((Y*3/2)); sleep 8
  adb exec-out screencap -p > /tmp/logs/$a-tap.png
  # rotate to landscape and back (tablets are often held sideways)
  adb shell settings put system accelerometer_rotation 0; adb shell settings put system user_rotation 1; sleep 6
  adb exec-out screencap -p > /tmp/logs/$a-land.png
  adb shell settings put system user_rotation 0; sleep 4
  echo "pid: $(adb shell pidof com.meowjong)" >> /tmp/logs/$a-install.txt
  adb exec-out screencap -p > /tmp/logs/$a.png
  adb logcat -d -v time > /tmp/logs/$a-logcat-full.txt
  grep -E "AndroidRuntime|FATAL|Capacitor|chromium|Console|com.meowjong|DEBUG|tombstone|ANR|Ads|libc" /tmp/logs/$a-logcat-full.txt | tail -400 > /tmp/logs/$a-logcat.txt
  adb shell am force-stop com.meowjong
done
true
