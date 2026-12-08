#!/usr/bin/env bash

KEYSTORE_FILE="daftar-hesab-release.jks"
KEY_ALIAS="daftarhesab"

echo "=== مرحله ۱: بررسی keystore ==="
if [ -f "$KEYSTORE_FILE" ] && [ -f keystore_info_KEEP_SAFE.txt ]; then
  echo "keystore موجود است."
  KEYSTORE_PASSWORD="$(grep '^KEYSTORE_PASSWORD=' keystore_info_KEEP_SAFE.txt | cut -d= -f2-)"
  KEY_PASSWORD="$(grep '^KEY_PASSWORD=' keystore_info_KEEP_SAFE.txt | cut -d= -f2-)"
else
  echo "ساخت keystore جدید..."
  rm -f "$KEYSTORE_FILE"
  KEYSTORE_PASSWORD="DaftarHesab$(openssl rand -hex 8)"
  KEY_PASSWORD="$KEYSTORE_PASSWORD"
  keytool -genkeypair -v \
    -keystore "$KEYSTORE_FILE" \
    -storepass "$KEYSTORE_PASSWORD" \
    -keypass "$KEY_PASSWORD" \
    -alias "$KEY_ALIAS" \
    -keyalg RSA -keysize 2048 -validity 9125 \
    -dname "CN=Daftar Hesab, O=Daftar Hesab, C=AF"
  {
    echo "KEYSTORE_FILE=$KEYSTORE_FILE"
    echo "KEY_ALIAS=$KEY_ALIAS"
    echo "KEYSTORE_PASSWORD=$KEYSTORE_PASSWORD"
    echo "KEY_PASSWORD=$KEY_PASSWORD"
  } > keystore_info_KEEP_SAFE.txt
  echo "keystore ساخته شد."
fi

echo ""
echo "=== مرحله ۲: ذخیره Secrets در GitHub ==="
base64 -w 0 "$KEYSTORE_FILE" > release_keystore_base64.txt
gh secret set RELEASE_KEYSTORE_BASE64 < release_keystore_base64.txt && echo "OK RELEASE_KEYSTORE_BASE64"
printf "%s" "$KEYSTORE_PASSWORD" | gh secret set KEYSTORE_PASSWORD && echo "OK KEYSTORE_PASSWORD"
printf "%s" "$KEY_ALIAS" | gh secret set KEY_ALIAS && echo "OK KEY_ALIAS"
printf "%s" "$KEY_PASSWORD" | gh secret set KEY_PASSWORD && echo "OK KEY_PASSWORD"

echo ""
echo "=== مرحله ۳: اطمینان از وجود فایل workflow ==="
mkdir -p .github/workflows
cat > .github/workflows/release-apk-aab.yml <<'EOF'
name: Build Official Release

on:
  workflow_dispatch:
  push:
    branches: [ "main" ]

jobs:
  release:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout
        uses: actions/checkout@v4

      - name: Set up JDK 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 17

      - name: Prepare Android SDK
        run: |
          SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
          yes | "$SDKM" --licenses > /dev/null 2>&1 || true
          "$SDKM" --install "platforms;android-35" "build-tools;35.0.0" "platform-tools" > /dev/null
          echo "sdk.dir=$ANDROID_HOME" > local.properties

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: 8.10.2

      - name: Decode release keystore
        run: echo "${{ secrets.RELEASE_KEYSTORE_BASE64 }}" | base64 -d > release.jks

      - name: Build release APK and AAB
        env:
          KEYSTORE_FILE: release.jks
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: gradle clean assembleRelease bundleRelease --no-daemon --stacktrace

      - name: Show SHA fingerprints
        env:
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
        run: |
          keytool -list -v -keystore release.jks -storepass "$KEYSTORE_PASSWORD" -alias "$KEY_ALIAS" > signing_fingerprints.txt
          cat signing_fingerprints.txt

      - name: Upload official APK
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-official-release-apk
          path: app/build/outputs/apk/release/app-release.apk

      - name: Upload official AAB
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-google-play-aab
          path: app/build/outputs/bundle/release/app-release.aab

      - name: Upload fingerprints
        uses: actions/upload-artifact@v4
        with:
          name: signing-fingerprints-sha1-sha256
          path: signing_fingerprints.txt
EOF
echo "workflow آماده شد."

echo ""
echo "=== مرحله ۴: محافظت از کلید ==="
cat > .gitignore <<'EOF'
.gradle/
build/
app/build/
local.properties
*.log
*.logbash
*.jks
*.keystore
release_keystore_base64.txt
keystore_info_KEEP_SAFE.txt
signing_fingerprints_LOCAL_KEEP_SAFE.txt
EOF

echo ""
echo "=== مرحله ۵: Push به GitHub ==="
git rm -f --cached daftar-hesab-release.jks release_keystore_base64.txt keystore_info_KEEP_SAFE.txt 2>/dev/null
git add -A
git commit -m "Official release workflow with signed APK and AAB"
git push origin main
echo "نتیجه push: $?"

echo ""
echo "=== مرحله ۶: اجرای workflow ==="
sleep 12
gh workflow list
gh workflow run release-apk-aab.yml --ref main
sleep 10
gh run list --limit 3

echo ""
echo "تمام شد. حالا GitHub > Actions را باز کنید."
