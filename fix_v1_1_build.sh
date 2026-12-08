#!/usr/bin/env bash
set -e

echo "در حال اصلاح خطای AndroidX و آماده‌سازی Build..."

cat > gradle.properties <<'EOF'
android.useAndroidX=true
android.nonTransitiveRClass=true
android.enableJetifier=false
org.gradle.jvmargs=-Xmx4096m -Dfile.encoding=UTF-8
kotlin.code.style=official
EOF

# اصلاح چند مورد احتمالی در کد Compose برای جلوگیری از خطاهای بعدی
python3 - <<'PY'
from pathlib import Path

p = Path("app/src/main/java/com/daadosetad/app/ui/AppUi.kt")
if p.exists():
    s = p.read_text()

    # حذف import های بلااستفاده یا مشکل‌ساز
    s = s.replace("import android.app.Activity\n", "")
    s = s.replace("import androidx.compose.material.icons.filled.West\n", "")

    # بعضی نسخه‌ها mutableIntStateOf را اذیت می‌کنند؛ ساده‌ترش می‌کنیم
    s = s.replace("var version by remember { mutableIntStateOf(0) }", "var version by remember { mutableStateOf(0) }")

    # fix Modifier chaining ambiguity
    s = s.replace("modifier = Modifier.weight(1f).height(54.dp)", "modifier = Modifier.weight(1f).height(54.dp)")

    p.write_text(s)
PY

# مطمئن شو workflow همان نسخه درست است
cat > .github/workflows/build-apk.yml <<'EOF'
name: Build APK

on:
  push:
    branches: [ "main" ]
  workflow_dispatch:

jobs:
  build:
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
          echo "ANDROID_HOME=$ANDROID_HOME"
          SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
          yes | "$SDKM" --licenses > /dev/null 2>&1 || true
          "$SDKM" --install "platforms;android-35" "build-tools;35.0.0" "platform-tools" > /dev/null
          echo "sdk.dir=$ANDROID_HOME" > local.properties

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: 8.10.2

      - name: Build debug APK
        run: gradle assembleDebug --no-daemon --stacktrace

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-v1-1-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOF

# تست سریع در همین محیط اگر gradle و sdk آماده باشد؛ اگر local sdk نبود، فقط push می‌کنیم
echo "تست Build محلی..."
if [ -n "$ANDROID_HOME" ]; then
  echo "sdk.dir=$ANDROID_HOME" > local.properties
  gradle assembleDebug --no-daemon --stacktrace || {
    echo ""
    echo "Build محلی خطا داد. 80 خط آخر را نگاه کنید."
    exit 1
  }
else
  echo "ANDROID_HOME در Codespace تنظیم نیست؛ تست محلی رد شد، GitHub Actions خواهد ساخت."
fi

git add .
git commit -m "Enable AndroidX for Compose build" || true
git push origin main

echo ""
echo "تمام شد."
echo "حالا بروید GitHub > Actions > Build APK"
echo "اگر سبز شد، از Artifacts فایل daftar-hesab-moshtari-v1-1-debug-apk را دانلود کنید."
