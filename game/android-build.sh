#!/bin/sh
set -eu
cd "$(dirname "$0")"
engine=${GODOT:-"$HOME/.local/bin/godot-4.5.1"}
sdk=${ANDROID_HOME:-"$HOME/Android/Sdk"}
export JAVA_HOME=${JAVA_HOME:-"$HOME/.local/opt/mb-jdk17"}
export PATH="$JAVA_HOME/bin:$sdk/build-tools/35.0.0:$PATH"
apk=builds/MiniBattle-debug.apk
mkdir -p builds
"$engine" --headless --editor --import --path .
"$engine" --headless --path . --export-debug Android "$PWD/$apk"
apksigner verify "$apk"
aapt dump badging "$apk" > builds/badging.txt
grep -F "package: name='org.bscs24f03.minibattle'" builds/badging.txt
grep -F "uses-permission: name='android.permission.INTERNET'" builds/badging.txt
grep -F "application-debuggable" builds/badging.txt
for abi in arm64-v8a armeabi-v7a x86_64; do
    grep '^native-code:' builds/badging.txt | grep -q "$abi"
done
sha256sum "$apk"
