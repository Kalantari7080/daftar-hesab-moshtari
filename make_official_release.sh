#!/usr/bin/env bash
set -e

echo "شروع ساخت نسخه رسمی دفتر حساب مشتری..."

APP_VERSION_NAME="1.1.0"
APP_VERSION_CODE="2"
KEYSTORE_FILE="daftar-hesab-release.jks"
KEY_ALIAS="daftarhesab"

mkdir -p app/src/main/res/mipmap-mdpi
mkdir -p app/src/main/res/mipmap-hdpi
mkdir -p app/src/main/res/mipmap-xhdpi
mkdir -p app/src/main/res/mipmap-xxhdpi
mkdir -p app/src/main/res/mipmap-xxxhdpi
mkdir -p app/src/main/res/mipmap-anydpi-v26
mkdir -p app/src/main/res/drawable
mkdir -p app/src/main/res/values
mkdir -p .github/workflows

echo "۱) ساخت آیکن کتاب سه‌بعدی..."

python3 - <<'PY'
import sys, subprocess, os, math

try:
    from PIL import Image, ImageDraw, ImageFont, ImageFilter
except Exception:
    subprocess.check_call([sys.executable, "-m", "pip", "install", "--user", "pillow"])
    from PIL import Image, ImageDraw, ImageFont, ImageFilter

sizes = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

def find_font():
    candidates = [
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        "/usr/share/fonts/truetype/noto/NotoNaskhArabic-Bold.ttf",
        "/usr/share/fonts/truetype/noto/NotoSansArabic-Bold.ttf",
        "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf",
    ]
    for c in candidates:
        if os.path.exists(c):
            return c
    return None

font_path = find_font()

def rounded_rect(draw, box, radius, fill, outline=None, width=1):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)

def make_icon(size):
    scale = size / 192.0
    img = Image.new("RGBA", (size, size), (0,0,0,0))

    # background gradient
    bg = Image.new("RGBA", (size, size), (0,0,0,0))
    px = bg.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * size)
            r = int(226 * (1-t) + 192 * t)
            g = int(244 * (1-t) + 234 * t)
            b = int(255 * (1-t) + 255 * t)
            px[x,y] = (r,g,b,255)

    mask = Image.new("L", (size,size), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((4*scale,4*scale,size-4*scale,size-4*scale), radius=int(38*scale), fill=255)
    img.alpha_composite(bg)
    img.putalpha(mask)

    layer = Image.new("RGBA", (size,size), (0,0,0,0))
    d = ImageDraw.Draw(layer)

    # shadow
    shadow = Image.new("RGBA", (size,size), (0,0,0,0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle((43*scale, 43*scale, 154*scale, 158*scale), radius=int(17*scale), fill=(0,31,84,90))
    shadow = shadow.filter(ImageFilter.GaussianBlur(int(7*scale)))
    layer.alpha_composite(shadow)

    # book pages side
    d.polygon([
        (56*scale, 42*scale),
        (151*scale, 56*scale),
        (151*scale, 150*scale),
        (56*scale, 137*scale),
    ], fill=(231, 210, 156, 255))

    # page stripes
    for i in range(8):
        y = (60 + i*10) * scale
        d.line((61*scale, y, 145*scale, (y+12*scale)), fill=(190,165,105,130), width=max(1,int(1.2*scale)))

    # book cover back thickness
    d.polygon([
        (45*scale, 35*scale),
        (139*scale, 48*scale),
        (151*scale, 59*scale),
        (56*scale, 46*scale),
    ], fill=(0, 98, 130, 255))

    d.polygon([
        (139*scale, 48*scale),
        (151*scale, 59*scale),
        (151*scale, 149*scale),
        (139*scale, 136*scale),
    ], fill=(0, 80, 112, 255))

    # front cover
    d.rounded_rectangle(
        (39*scale, 32*scale, 139*scale, 139*scale),
        radius=int(14*scale),
        fill=(21,101,192,255),
        outline=(9,61,135,255),
        width=max(1,int(2*scale))
    )

    # cover gradient overlay
    for i in range(int(100*scale)):
        alpha = int(70 * (1 - i/(100*scale)))
        x = int((39*scale) + i)
        d.line((x, 34*scale, x, 138*scale), fill=(0,166,166,alpha), width=1)

    # spine
    d.rounded_rectangle((39*scale, 32*scale, 58*scale, 139*scale), radius=int(12*scale), fill=(13,71,161,255))
    d.line((61*scale, 42*scale, 61*scale, 128*scale), fill=(116,216,221,150), width=max(1,int(2*scale)))

    # small ledger lines
    d.rounded_rectangle((70*scale, 73*scale, 127*scale, 78*scale), radius=int(3*scale), fill=(255,255,255,85))
    d.rounded_rectangle((70*scale, 85*scale, 122*scale, 89*scale), radius=int(3*scale), fill=(255,255,255,65))
    d.rounded_rectangle((70*scale, 97*scale, 128*scale, 101*scale), radius=int(3*scale), fill=(255,255,255,55))

    # Persian text. Note: rendering depends on system font support.
    text = "دفتر حساب"
    if font_path:
        font_size = max(8, int(21*scale))
        font = ImageFont.truetype(font_path, font_size)
    else:
        font = ImageFont.load_default()

    # Try to fit
    for fs in range(max(8,int(22*scale)), max(7,int(11*scale)), -1):
        if font_path:
            font = ImageFont.truetype(font_path, fs)
        bbox = d.textbbox((0,0), text, font=font)
        tw = bbox[2]-bbox[0]
        if tw < 75*scale:
            break

    bbox = d.textbbox((0,0), text, font=font)
    tw = bbox[2]-bbox[0]
    th = bbox[3]-bbox[1]
    tx = 90*scale - tw/2
    ty = 50*scale - th/2

    # text shadow
    d.text((tx+1*scale, ty+1*scale), text, font=font, fill=(0,38,90,170))
    d.text((tx, ty), text, font=font, fill=(255,255,255,255))

    # highlight
    d.arc((48*scale, 38*scale, 132*scale, 130*scale), 205, 300, fill=(255,255,255,80), width=max(1,int(2*scale)))

    img.alpha_composite(layer)
    return img

for folder, size in sizes.items():
    os.makedirs(f"app/src/main/res/{folder}", exist_ok=True)
    icon = make_icon(size)
    icon.save(f"app/src/main/res/{folder}/ic_launcher.png")
    icon.save(f"app/src/main/res/{folder}/ic_launcher_round.png")

print("Icon files created.")
PY

cat > app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher"/>
</adaptive-icon>
EOF

cat > app/src/main/res/mipmap-anydpi-v26/ic_launcher_round.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@mipmap/ic_launcher_round"/>
</adaptive-icon>
EOF

cat > app/src/main/res/drawable/ic_launcher_background.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient
        android:startColor="#E3F2FD"
        android:centerColor="#D7F7FA"
        android:endColor="#C0EAFF"
        android:angle="135"/>
</shape>
EOF

echo "۲) تنظیم Manifest با آیکن رسمی..."

python3 - <<'PY'
from pathlib import Path
p = Path("app/src/main/AndroidManifest.xml")
s = p.read_text()
if 'android:icon="@mipmap/ic_launcher"' not in s:
    s = s.replace(
        'android:allowBackup="false"',
        'android:allowBackup="false"\n        android:icon="@mipmap/ic_launcher"\n        android:roundIcon="@mipmap/ic_launcher_round"'
    )
p.write_text(s)
PY

echo "۳) تنظیم نسخه Release در Gradle..."

cat > app/build.gradle <<'EOF'
plugins {
    id "com.android.application"
    id "org.jetbrains.kotlin.android"
    id "org.jetbrains.kotlin.plugin.compose"
}

android {
    namespace "com.daadosetad.app"
    compileSdk 35

    defaultConfig {
        applicationId "com.daadosetad.app"
        minSdk 26
        targetSdk 35
        versionCode 2
        versionName "1.1.0"
    }

    signingConfigs {
        release {
            storeFile file(System.getenv("KEYSTORE_FILE") ?: "release.jks")
            storePassword System.getenv("KEYSTORE_PASSWORD") ?: ""
            keyAlias System.getenv("KEY_ALIAS") ?: ""
            keyPassword System.getenv("KEY_PASSWORD") ?: ""
        }
    }

    buildTypes {
        debug {
            minifyEnabled false
        }

        release {
            signingConfig signingConfigs.release
            minifyEnabled false
            shrinkResources false
        }
    }

    buildFeatures {
        compose true
    }

    compileOptions {
        sourceCompatibility JavaVersion.VERSION_17
        targetCompatibility JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation platform("androidx.compose:compose-bom:2024.11.00")
    implementation "androidx.activity:activity-compose:1.9.3"
    implementation "androidx.compose.ui:ui"
    implementation "androidx.compose.ui:ui-tooling-preview"
    implementation "androidx.compose.material3:material3"
    implementation "androidx.compose.material:material-icons-extended"
    implementation "androidx.core:core-ktx:1.15.0"
    implementation "androidx.lifecycle:lifecycle-runtime-ktx:2.8.7"
    debugImplementation "androidx.compose.ui:ui-tooling"
}
EOF

cat > gradle.properties <<'EOF'
android.useAndroidX=true
android.nonTransitiveRClass=true
android.enableJetifier=false
org.gradle.jvmargs=-Xmx4096m -Dfile.encoding=UTF-8
kotlin.code.style=official
EOF

echo "۴) ساخت keystore دائمی و ذخیره امن در GitHub Secrets..."

if [ ! -f "$KEYSTORE_FILE" ]; then
  KEYSTORE_PASSWORD="$(openssl rand -base64 24 | tr -d '\n' | tr '/+' 'Aa' | cut -c1-24)"
  KEY_PASSWORD="$(openssl rand -base64 24 | tr -d '\n' | tr '/+' 'Bb' | cut -c1-24)"

  keytool -genkeypair \
    -v \
    -keystore "$KEYSTORE_FILE" \
    -storepass "$KEYSTORE_PASSWORD" \
    -keypass "$KEY_PASSWORD" \
    -alias "$KEY_ALIAS" \
    -keyalg RSA \
    -keysize 2048 \
    -validity 9125 \
    -dname "CN=Daftar Hesab, O=Daftar Hesab, C=AF"

  {
    echo "دفتر حساب مشتری - اطلاعات کلید امضای دائمی"
    echo ""
    echo "خیلی مهم: این فایل را دانلود کنید و در دو جای امن نگه دارید."
    echo "اگر این فایل یا رمزها گم شود، نسخه‌های آینده روی نسخه رسمی نصب نمی‌شوند."
    echo ""
    echo "KEYSTORE_FILE=$KEYSTORE_FILE"
    echo "KEY_ALIAS=$KEY_ALIAS"
    echo "KEYSTORE_PASSWORD=$KEYSTORE_PASSWORD"
    echo "KEY_PASSWORD=$KEY_PASSWORD"
    echo ""
    echo "Package: com.daadosetad.app"
    echo "Version: $APP_VERSION_NAME"
    echo "VersionCode: $APP_VERSION_CODE"
  } > keystore_info_KEEP_SAFE.txt
else
  echo "Keystore از قبل وجود دارد."
  if [ -f keystore_info_KEEP_SAFE.txt ]; then
    KEYSTORE_PASSWORD="$(grep '^KEYSTORE_PASSWORD=' keystore_info_KEEP_SAFE.txt | cut -d= -f2-)"
    KEY_PASSWORD="$(grep '^KEY_PASSWORD=' keystore_info_KEEP_SAFE.txt | cut -d= -f2-)"
  else
    echo "فایل keystore_info_KEEP_SAFE.txt پیدا نشد. اگر keystore قدیمی است، رمزها لازم است."
    exit 1
  fi
fi

base64 -w 0 "$KEYSTORE_FILE" > release_keystore_base64.txt

if gh auth status >/dev/null 2>&1; then
  gh secret set RELEASE_KEYSTORE_BASE64 < release_keystore_base64.txt
  printf "%s" "$KEYSTORE_PASSWORD" | gh secret set KEYSTORE_PASSWORD
  printf "%s" "$KEY_ALIAS" | gh secret set KEY_ALIAS
  printf "%s" "$KEY_PASSWORD" | gh secret set KEY_PASSWORD
else
  echo "GitHub CLI لاگین نیست. Codespaces معمولاً لاگین است، اما اینجا نشد."
  echo "اول gh auth login را اجرا کنید."
  exit 1
fi

echo "۵) ساخت workflow رسمی Release..."

cat > .github/workflows/release-apk-aab.yml <<'EOF'
name: Build Official Release

on:
  workflow_dispatch:
  push:
    tags:
      - "v*"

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
          echo "ANDROID_HOME=$ANDROID_HOME"
          SDKM="$ANDROID_HOME/cmdline-tools/latest/bin/sdkmanager"
          yes | "$SDKM" --licenses > /dev/null 2>&1 || true
          "$SDKM" --install "platforms;android-35" "build-tools;35.0.0" "platform-tools" > /dev/null
          echo "sdk.dir=$ANDROID_HOME" > local.properties

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: 8.10.2

      - name: Decode release keystore
        run: |
          echo "${{ secrets.RELEASE_KEYSTORE_BASE64 }}" | base64 -d > release.jks

      - name: Build release APK and AAB
        env:
          KEYSTORE_FILE: release.jks
          KEYSTORE_PASSWORD: ${{ secrets.KEYSTORE_PASSWORD }}
          KEY_ALIAS: ${{ secrets.KEY_ALIAS }}
          KEY_PASSWORD: ${{ secrets.KEY_PASSWORD }}
        run: |
          gradle clean assembleRelease bundleRelease --no-daemon --stacktrace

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

      - name: Upload official AAB for Google Play
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-google-play-aab
          path: app/build/outputs/bundle/release/app-release.aab

      - name: Upload signing fingerprints
        uses: actions/upload-artifact@v4
        with:
          name: signing-fingerprints-sha1-sha256
          path: signing_fingerprints.txt
EOF

echo "۶) محافظت: keystore و رمزها داخل Git commit نمی‌روند..."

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
EOF

echo "۷) تست Build رسمی در خود Codespace..."

echo "sdk.dir=$ANDROID_HOME" > local.properties

KEYSTORE_FILE="$PWD/$KEYSTORE_FILE" \
KEYSTORE_PASSWORD="$KEYSTORE_PASSWORD" \
KEY_ALIAS="$KEY_ALIAS" \
KEY_PASSWORD="$KEY_PASSWORD" \
gradle clean assembleRelease bundleRelease --no-daemon --stacktrace

echo "۸) گرفتن SHA-1 و SHA-256 کلید..."

keytool -list -v \
  -keystore "$KEYSTORE_FILE" \
  -storepass "$KEYSTORE_PASSWORD" \
  -alias "$KEY_ALIAS" > signing_fingerprints_LOCAL_KEEP_SAFE.txt

echo ""
echo "اثر انگشت امضا:"
cat signing_fingerprints_LOCAL_KEEP_SAFE.txt | grep -E "SHA1:|SHA256:" || true

echo "۹) Commit و Push..."

git add .
git commit -m "Prepare official release build with 3D book icon and signing workflow" || true
git push origin main

echo "۱۰) اجرای دستی workflow رسمی..."

gh workflow run "Build Official Release" --ref main || true

echo ""
echo "تمام شد."
echo ""
echo "حالا بروید GitHub > Actions > Build Official Release"
echo "وقتی سبز شد، از Artifacts این‌ها را دانلود کنید:"
echo "1) daftar-hesab-moshtari-official-release-apk"
echo "2) daftar-hesab-moshtari-google-play-aab"
echo "3) signing-fingerprints-sha1-sha256"
echo ""
echo "خیلی مهم:"
echo "در Codespace فایل‌های زیر را هم دانلود و در جای امن نگه دارید:"
echo "- $KEYSTORE_FILE"
echo "- keystore_info_KEEP_SAFE.txt"
echo "- signing_fingerprints_LOCAL_KEEP_SAFE.txt"
echo ""
echo "نکته نصب:"
echo "اگر نسخه Debug قبلی نصب است، ممکن است نسخه Release روی آن آپدیت نشود."
echo "در آن حالت نسخه قبلی را حذف کنید و بعد APK رسمی را نصب کنید."
