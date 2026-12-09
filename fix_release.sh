#!/usr/bin/env bash

KS="daftar-hesab-release.jks"
ALIAS="daftarhesab"

if [ ! -f "$KS" ] || [ ! -f keystore_info_KEEP_SAFE.txt ]; then
  echo "فایل keystore یا keystore_info_KEEP_SAFE.txt پیدا نشد. اینجا متوقف شدم."
  exit 1
fi

PASS="$(grep '^KEYSTORE_PASSWORD=' keystore_info_KEEP_SAFE.txt | cut -d= -f2-)"

echo "=== ۱) بررسی کلید روی همین سیستم ==="
if keytool -list -keystore "$KS" -storepass "$PASS" -alias "$ALIAS" >/dev/null 2>&1; then
  echo "OK: کلید با alias و رمز درست باز شد"
else
  echo "خطا: کلید با این alias و رمز باز نشد. خروجی زیر را بفرستید:"
  keytool -list -keystore "$KS" -storepass "$PASS"
  exit 1
fi

echo ""
echo "=== ۲) ذخیره Secrets (رمز کلید و رمز فایل یکی می‌شود) ==="
base64 -w 0 "$KS" > release_keystore_base64.txt
(
  unset GITHUB_TOKEN
  gh secret set RELEASE_KEYSTORE_BASE64 < release_keystore_base64.txt && echo "OK RELEASE_KEYSTORE_BASE64"
  printf "%s" "$PASS" | gh secret set KEYSTORE_PASSWORD && echo "OK KEYSTORE_PASSWORD"
  printf "%s" "$ALIAS" | gh secret set KEY_ALIAS && echo "OK KEY_ALIAS"
  printf "%s" "$PASS" | gh secret set KEY_PASSWORD && echo "OK KEY_PASSWORD"
  echo "--- لیست Secrets ---"
  gh secret list
)

echo ""
echo "=== ۳) workflow رسمی (فقط APK، با بررسی Secrets) ==="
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

      - name: Decode and verify keystore
        env:
          B64: ${{ secrets.RELEASE_KEYSTORE_BASE64 }}
          SP: ${{ secrets.KEYSTORE_PASSWORD }}
          KA: ${{ secrets.KEY_ALIAS }}
          KP: ${{ secrets.KEY_PASSWORD }}
        run: |
          [ -n "$B64" ] || { echo "Secret RELEASE_KEYSTORE_BASE64 خالی است"; exit 1; }
          [ -n "$SP" ] || { echo "Secret KEYSTORE_PASSWORD خالی است"; exit 1; }
          [ -n "$KA" ] || { echo "Secret KEY_ALIAS خالی است"; exit 1; }
          [ -n "$KP" ] || { echo "Secret KEY_PASSWORD خالی است"; exit 1; }
          printf "%s" "$B64" | base64 -d > "$GITHUB_WORKSPACE/release.jks"
          ls -l "$GITHUB_WORKSPACE/release.jks"
          keytool -list -keystore "$GITHUB_WORKSPACE/release.jks" -storepass "$SP" -alias "$KA"

      - name: Build release APK
        env:
          KEYSTORE_FILE: ${{ github.workspace }}/release.jks
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: gradle clean assembleRelease --no-daemon --stacktrace

      - name: Save SHA fingerprints
        env:
          SP: ${{ secrets.KEYSTORE_PASSWORD }}
          KA: ${{ secrets.KEY_ALIAS }}
        run: keytool -list -v -keystore "$GITHUB_WORKSPACE/release.jks" -storepass "$SP" -alias "$KA" > signing_fingerprints.txt

      - name: Upload official APK
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-official-release-apk
          path: app/build/outputs/apk/release/app-release.apk

      - name: Upload fingerprints
        uses: actions/upload-artifact@v4
        with:
          name: signing-fingerprints-sha1-sha256
          path: signing_fingerprints.txt
EOF

echo ""
echo "=== ۴) اطمینان از اینکه کلید وارد Git نمی‌شود ==="
git rm -r -f --cached daftar-hesab-release.jks keystore_info_KEEP_SAFE.txt release_keystore_base64.txt 2>/dev/null
grep -q '^\*\.jks' .gitignore || echo '*.jks' >> .gitignore
grep -q 'keystore_info_KEEP_SAFE' .gitignore || echo 'keystore_info_KEEP_SAFE.txt' >> .gitignore
grep -q 'release_keystore_base64' .gitignore || echo 'release_keystore_base64.txt' >> .gitignore
echo "فایل‌های کلید داخل Git:"
git ls-files | grep -E 'jks|keystore|base64' || echo "هیچ‌کدام (درست است)"

echo ""
echo "=== ۵) Push ==="
git add -A
git commit -m "Fix release signing: set secrets, verify keystore, APK only"
git push origin main && echo "PUSH OK" || echo "PUSH FAILED"

sleep 15
gh run list --limit 3
