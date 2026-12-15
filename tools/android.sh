#!/usr/bin/env bash
# Linux preview build with the official, pre-built Godot template.
set -euo pipefail
cd "$(dirname "$0")/.."
: "${ANDROID_HOME:?Set ANDROID_HOME to the Android SDK directory}"
: "${JAVA_HOME:?Set JAVA_HOME to a Java 17+ installation}"
[[ "$(godot --version)" == 4.6.3.stable.* ]] || { echo 'Expected Godot 4.6.3 stable'; exit 1; }
sdk="$ANDROID_HOME/build-tools/36.0.0"
mkdir -p build
apk="$PWD/build/AfterFallZ.apk"
log_dir=$(mktemp -d)
alias_name=afterfallz-preview
export AFZ_PREVIEW_PASSWORD=android
key="${AFZ_PREVIEW_KEY:-${XDG_DATA_HOME:-$HOME/.local/share}/AfterFallZ-keys/preview.p12}"
if [[ ! -f "$key" ]]; then
    mkdir -p "$(dirname "$key")"
    (umask 077
    keytool -genkeypair -keystore "$key" -storetype PKCS12 -storepass:env AFZ_PREVIEW_PASSWORD \
        -alias "$alias_name" -keyalg RSA -keysize 3072 -validity 10000 \
        -dname 'CN=AfterFallZ Local Preview' -noprompt)
fi

godot --headless --path game --import 2>&1 | tee "$log_dir/import.log"
godot --headless --path game --export-release Android "$log_dir/unsigned.apk" 2>&1 | tee "$log_dir/export.log"
if grep -E '^(SCRIPT )?ERROR:' "$log_dir"/*.log; then
    exit 1
fi
# The 4.6.3 exporter moves themed_icon.xml to icon.xml, leaving the original
# resource ID pointing to a missing entry. Supply the same compiled adaptive
# icon under both names before alignment and signing.
(
    cd "$log_dir"
    icons=res/mipmap-anydpi-v26
    if ! unzip -Z1 unsigned.apk "$icons/themed_icon.xml" >/dev/null 2>&1; then
        mkdir -p "$icons"
        unzip -p unsigned.apk "$icons/icon.xml" > "$icons/themed_icon.xml"
        zip -q unsigned.apk "$icons/themed_icon.xml"
    fi
)
"$sdk/zipalign" -P 16 4 "$log_dir/unsigned.apk" "$log_dir/aligned.apk"
"$sdk/apksigner" sign --ks "$key" --ks-key-alias "$alias_name" --ks-pass env:AFZ_PREVIEW_PASSWORD \
    --out "$log_dir/preview.apk" "$log_dir/aligned.apk"
"$sdk/apksigner" verify --verbose --print-certs "$log_dir/preview.apk"
"$sdk/zipalign" -c -P 16 4 "$log_dir/preview.apk"
"$sdk/aapt2" dump badging "$log_dir/preview.apk" > "$log_dir/manifest"
grep -F "package: name='com.mohsen111ai.afterfallz.preview'" "$log_dir/manifest"
grep -Fx "native-code: 'arm64-v8a'" "$log_dir/manifest"
grep -F "android.hardware.screen.landscape" "$log_dir/manifest"
grep -Fx "application-label:'AfterFallZ'" "$log_dir/manifest"
if grep -q 'android.permission.INTERNET' "$log_dir/manifest"; then
    echo 'Unexpected internet permission' >&2
    exit 1
fi
unzip -Z1 "$log_dir/preview.apk" > "$log_dir/files"
for file in Anton-OFL.txt BarlowCondensed-OFL.txt; do
    grep -F "assets/fonts/$file" "$log_dir/files"
done
tools/test.sh "$log_dir/preview.apk"
cp "$log_dir/preview.apk" "$apk"
sha256sum "$apk"
