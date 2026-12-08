#!/usr/bin/env bash
set -e

echo "ساخت پروژه دفتر حساب مشتری..."

mkdir -p app/src/main/java/com/daadosetad/app
mkdir -p .github/workflows

cat > settings.gradle <<'EOF'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}
dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}
rootProject.name = "DaftarHesabMoshtari"
include ":app"
EOF

cat > build.gradle <<'EOF'
plugins {
    id "com.android.application" version "8.7.3" apply false
}
EOF

cat > app/build.gradle <<'EOF'
plugins {
    id "com.android.application"
}

android {
    namespace "com.daadosetad.app"
    compileSdk 35

    defaultConfig {
        applicationId "com.daadosetad.app"
        minSdk 26
        targetSdk 35
        versionCode 1
        versionName "1.0.0"
    }
}

EOF

cat > app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <application
        android:allowBackup="false"
        android:label="دفتر حساب مشتری"
        android:supportsRtl="true"
        android:theme="@style/AppTheme">
        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>
    </application>
</manifest>
EOF

mkdir -p app/src/main/res/values
cat > app/src/main/res/values/styles.xml <<'EOF'
<resources>
    <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowLightStatusBar">false</item>
        <item name="android:colorAccent">#1565C0</item>
    </style>
</resources>
EOF

cat > app/src/main/java/com/daadosetad/app/MainActivity.java <<'EOF'
package com.daadosetad.app;

import android.app.*;
import android.os.*;
import android.content.*;
import android.graphics.Color;
import android.view.*;
import android.view.inputmethod.InputMethodManager;
import android.widget.*;
import org.json.*;
import java.io.*;
import java.text.*;
import java.util.*;

public class MainActivity extends Activity {
    LinearLayout root, list;
    ArrayList<Customer> customers = new ArrayList<>();
    HashMap<Long, ArrayList<Tx>> transactions = new HashMap<>();
    long currentCustomerId = -1;
    final String PREF = "daftar_hesab_data";
    final int BLUE = Color.rgb(21,101,192);
    final int GREEN = Color.rgb(46,125,50);
    final int RED = Color.rgb(198,40,40);
    final int GRAY = Color.rgb(117,117,117);

    static class Customer {
        long id, createdAt;
        String name, phone, address, note;
    }

    static class Tx {
        long id, customerId, amount, date;
        String type, note;
    }

    @Override public void onCreate(Bundle b) {
        super.onCreate(b);
        getWindow().setStatusBarColor(BLUE);
        load();
        showCustomers();
    }

    TextView tv(String text, int sp, int color, int style) {
        TextView v = new TextView(this);
        v.setText(text);
        v.setTextSize(sp);
        v.setTextColor(color);
        v.setTypeface(null, style);
        v.setGravity(Gravity.RIGHT);
        v.setPadding(dp(8), dp(4), dp(8), dp(4));
        return v;
    }

    Button btn(String text) {
        Button b = new Button(this);
        b.setText(text);
        b.setAllCaps(false);
        b.setTextSize(15);
        return b;
    }

    EditText input(String hint, int type) {
        EditText e = new EditText(this);
        e.setHint(hint);
        e.setTextDirection(View.TEXT_DIRECTION_RTL);
        e.setGravity(Gravity.RIGHT);
        e.setInputType(type);
        return e;
    }

    void base(String title) {
        root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setLayoutDirection(View.LAYOUT_DIRECTION_RTL);
        root.setBackgroundColor(Color.rgb(245,245,245));

        TextView bar = tv(title, 20, Color.WHITE, 1);
        bar.setBackgroundColor(BLUE);
        bar.setPadding(dp(16), dp(18), dp(16), dp(14));
        root.addView(bar, new LinearLayout.LayoutParams(-1, -2));

        setContentView(root);
    }

    void showCustomers() {
        currentCustomerId = -1;
        base("دفتر حساب مشتری");

        LinearLayout top = new LinearLayout(this);
        top.setOrientation(LinearLayout.HORIZONTAL);
        top.setPadding(dp(8), dp(8), dp(8), dp(4));

        Button add = btn("+ افزودن مشتری");
        add.setOnClickListener(v -> addCustomerDialog());
        Button backup = btn("پشتیبان");
        backup.setOnClickListener(v -> backupDialog());

        top.addView(add, new LinearLayout.LayoutParams(0, -2, 1));
        top.addView(backup, new LinearLayout.LayoutParams(0, -2, 1));
        root.addView(top);

        ScrollView sv = new ScrollView(this);
        list = new LinearLayout(this);
        list.setOrientation(LinearLayout.VERTICAL);
        sv.addView(list);
        root.addView(sv, new LinearLayout.LayoutParams(-1, 0, 1));
        drawCustomers("");
    }

    void drawCustomers(String q) {
        list.removeAllViews();
        if (customers.size() == 0) {
            TextView empty = tv("هنوز مشتری ثبت نشده است.\nروی «افزودن مشتری» بزنید.", 16, GRAY, 0);
            empty.setGravity(Gravity.CENTER);
            empty.setPadding(dp(16), dp(60), dp(16), dp(16));
            list.addView(empty);
            return;
        }

        for (Customer c : customers) {
            long bal = balance(c.id);
            LinearLayout card = new LinearLayout(this);
            card.setOrientation(LinearLayout.VERTICAL);
            card.setBackgroundColor(Color.WHITE);
            card.setPadding(dp(14), dp(12), dp(14), dp(12));

            TextView name = tv(c.name, 18, Color.BLACK, 1);
            TextView phone = tv(c.phone == null || c.phone.isEmpty() ? "" : c.phone, 13, GRAY, 0);
            TextView b = tv(balanceText(bal), 15, balanceColor(bal), 1);

            card.addView(name);
            if (!phone.getText().toString().isEmpty()) card.addView(phone);
            card.addView(b);
            card.setOnClickListener(v -> showDetail(c.id));

            LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(-1, -2);
            lp.setMargins(dp(10), dp(6), dp(10), dp(6));
            list.addView(card, lp);
        }
    }

    void showDetail(long customerId) {
        currentCustomerId = customerId;
        Customer c = findCustomer(customerId);
        if (c == null) { showCustomers(); return; }

        base(c.name);

        LinearLayout actions = new LinearLayout(this);
        actions.setOrientation(LinearLayout.HORIZONTAL);
        actions.setPadding(dp(8), dp(8), dp(8), dp(4));

        Button back = btn("بازگشت");
        back.setOnClickListener(v -> showCustomers());
        Button add = btn("+ داد و ستد");
        add.setOnClickListener(v -> addTxDialog(customerId));
        Button exp = btn("خروجی");
        exp.setOnClickListener(v -> exportCustomer(customerId));

        actions.addView(back, new LinearLayout.LayoutParams(0, -2, 1));
        actions.addView(add, new LinearLayout.LayoutParams(0, -2, 1));
        actions.addView(exp, new LinearLayout.LayoutParams(0, -2, 1));
        root.addView(actions);

        long gave = total(customerId, "GAVE");
        long rec = total(customerId, "RECEIVED");
        long bal = gave - rec;

        LinearLayout summary = new LinearLayout(this);
        summary.setOrientation(LinearLayout.VERTICAL);
        summary.setBackgroundColor(Color.WHITE);
        summary.setPadding(dp(14), dp(14), dp(14), dp(14));
        summary.addView(tv(balanceText(bal), 22, balanceColor(bal), 1));
        summary.addView(tv("مجموع دادم: " + money(gave) + " افغانی", 15, RED, 1));
        summary.addView(tv("مجموع گرفتم: " + money(rec) + " افغانی", 15, GREEN, 1));
        LinearLayout.LayoutParams slp = new LinearLayout.LayoutParams(-1, -2);
        slp.setMargins(dp(10), dp(8), dp(10), dp(8));
        root.addView(summary, slp);

        ScrollView sv = new ScrollView(this);
        list = new LinearLayout(this);
        list.setOrientation(LinearLayout.VERTICAL);
        sv.addView(list);
        root.addView(sv, new LinearLayout.LayoutParams(-1, 0, 1));

        ArrayList<Tx> arr = transactions.get(customerId);
        if (arr == null || arr.isEmpty()) {
            TextView empty = tv("هنوز داد و ستدی برای این مشتری ثبت نشده است.", 15, GRAY, 0);
            empty.setGravity(Gravity.CENTER);
            empty.setPadding(dp(16), dp(40), dp(16), dp(16));
            list.addView(empty);
            return;
        }

        Collections.sort(arr, (a,b) -> Long.compare(b.date, a.date));
        for (Tx t : arr) drawTx(t);
    }

    void drawTx(Tx t) {
        boolean gave = t.type.equals("GAVE");
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        card.setBackgroundColor(Color.WHITE);
        card.setPadding(dp(14), dp(10), dp(14), dp(10));

        card.addView(tv((gave ? "دادم" : "گرفتم") + "  " + money(t.amount) + " افغانی", 17, gave ? RED : GREEN, 1));
        card.addView(tv(afghanDate(t.date), 13, GRAY, 0));
        if (t.note != null && !t.note.isEmpty()) card.addView(tv(t.note, 14, Color.DKGRAY, 0));

        Button del = btn("حذف");
        del.setOnClickListener(v -> confirmDeleteTx(t));
        card.addView(del);

        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(-1, -2);
        lp.setMargins(dp(10), dp(5), dp(10), dp(5));
        list.addView(card, lp);
    }

    void addCustomerDialog() {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(4), dp(12), dp(4));

        EditText name = input("نام مشتری *", 1);
        EditText phone = input("شماره تماس", 3);
        EditText address = input("آدرس", 1);
        EditText note = input("توضیحات", 1);

        box.addView(name); box.addView(phone); box.addView(address); box.addView(note);

        new AlertDialog.Builder(this)
            .setTitle("افزودن مشتری")
            .setView(box)
            .setPositiveButton("ذخیره", (d,w) -> {
                String n = name.getText().toString().trim();
                if (n.isEmpty()) { toast("نام مشتری لازم است"); return; }
                Customer c = new Customer();
                c.id = System.currentTimeMillis();
                c.createdAt = c.id;
                c.name = n;
                c.phone = phone.getText().toString().trim();
                c.address = address.getText().toString().trim();
                c.note = note.getText().toString().trim();
                customers.add(0, c);
                save();
                showCustomers();
            })
            .setNegativeButton("انصراف", null)
            .show();
    }

    void addTxDialog(long customerId) {
        LinearLayout box = new LinearLayout(this);
        box.setOrientation(LinearLayout.VERTICAL);
        box.setPadding(dp(12), dp(4), dp(12), dp(4));

        RadioGroup rg = new RadioGroup(this);
        rg.setOrientation(RadioGroup.HORIZONTAL);
        RadioButton gave = new RadioButton(this); gave.setText("دادم"); gave.setId(1);
        RadioButton rec = new RadioButton(this); rec.setText("گرفتم"); rec.setId(2);
        rg.addView(gave); rg.addView(rec); rg.check(1);

        EditText amount = input("مبلغ به افغانی *", 2);
        EditText note = input("توضیحات", 1);
        TextView date = tv("تاریخ ثبت: " + afghanDate(System.currentTimeMillis()), 14, GRAY, 0);

        box.addView(rg); box.addView(amount); box.addView(note); box.addView(date);

        new AlertDialog.Builder(this)
            .setTitle("ثبت داد و ستد")
            .setView(box)
            .setPositiveButton("ثبت", (d,w) -> {
                long a;
                try { a = Long.parseLong(amount.getText().toString()); }
                catch(Exception e) { toast("مبلغ درست نیست"); return; }
                if (a <= 0) { toast("مبلغ درست نیست"); return; }

                Tx t = new Tx();
                t.id = System.currentTimeMillis();
                t.customerId = customerId;
                t.type = rg.getCheckedRadioButtonId() == 1 ? "GAVE" : "RECEIVED";
                t.amount = a;
                t.note = note.getText().toString().trim();
                t.date = System.currentTimeMillis();

                ArrayList<Tx> arr = transactions.get(customerId);
                if (arr == null) arr = new ArrayList<>();
                arr.add(t);
                transactions.put(customerId, arr);
                save();
                showDetail(customerId);
            })
            .setNegativeButton("انصراف", null)
            .show();
    }

    void confirmDeleteTx(Tx t) {
        new AlertDialog.Builder(this)
            .setTitle("حذف")
            .setMessage("این داد و ستد حذف شود؟")
            .setPositiveButton("بله", (d,w) -> {
                ArrayList<Tx> arr = transactions.get(t.customerId);
                if (arr != null) {
                    for (int i=0;i<arr.size();i++) if (arr.get(i).id == t.id) { arr.remove(i); break; }
                }
                save();
                showDetail(t.customerId);
            })
            .setNegativeButton("نه", null)
            .show();
    }

    void backupDialog() {
        new AlertDialog.Builder(this)
            .setTitle("پشتیبان")
            .setMessage("در این نسخه، اطلاعات داخل گوشی ذخیره می‌شود. با گزینه خروجی، برای هر مشتری فایل CSV می‌گیرید. پشتیبان Google Drive در نسخه بعدی با امضای دائمی و تنظیمات Google Cloud فعال می‌شود.")
            .setPositiveButton("باشه", null)
            .show();
    }

    void exportCustomer(long customerId) {
        Customer c = findCustomer(customerId);
        if (c == null) return;
        try {
            File dir = new File(getCacheDir(), "exports");
            dir.mkdirs();
            File f = new File(dir, "hesab_" + safe(c.name) + ".csv");
            OutputStreamWriter w = new OutputStreamWriter(new FileOutputStream(f), "UTF-8");
            w.write("\uFEFF");
            w.write("صورت حساب مشتری," + c.name + "\n");
            w.write("تاریخ,نوع,مبلغ افغانی,توضیحات\n");
            ArrayList<Tx> arr = transactions.get(customerId);
            if (arr != null) {
                for (Tx t : arr) {
                    w.write(afghanDate(t.date) + "," + (t.type.equals("GAVE") ? "دادم" : "گرفتم") + "," + t.amount + "," + clean(t.note) + "\n");
                }
            }
            long gave = total(customerId, "GAVE");
            long rec = total(customerId, "RECEIVED");
            long bal = gave - rec;
            w.write("\nمجموع دادم," + gave + "\n");
            w.write("مجموع گرفتم," + rec + "\n");
            w.write("مانده," + bal + "\n");
            w.close();

            Intent send = new Intent(Intent.ACTION_SEND);
            send.setType("text/csv");
            send.putExtra(Intent.EXTRA_TEXT, readFile(f));
            send.putExtra(Intent.EXTRA_SUBJECT, "صورت حساب " + c.name);
            startActivity(Intent.createChooser(send, "ارسال خروجی"));
        } catch(Exception e) {
            toast("خطا در خروجی: " + e.getMessage());
        }
    }

    String readFile(File f) throws Exception {
        BufferedReader br = new BufferedReader(new InputStreamReader(new FileInputStream(f), "UTF-8"));
        StringBuilder sb = new StringBuilder();
        String line;
        while ((line = br.readLine()) != null) sb.append(line).append("\n");
        br.close();
        return sb.toString();
    }

    void save() {
        try {
            JSONObject o = new JSONObject();
            JSONArray cs = new JSONArray();
            for (Customer c : customers) {
                JSONObject x = new JSONObject();
                x.put("id", c.id); x.put("name", c.name); x.put("phone", c.phone);
                x.put("address", c.address); x.put("note", c.note); x.put("createdAt", c.createdAt);
                cs.put(x);
            }
            JSONArray ts = new JSONArray();
            for (ArrayList<Tx> arr : transactions.values()) {
                for (Tx t : arr) {
                    JSONObject x = new JSONObject();
                    x.put("id", t.id); x.put("customerId", t.customerId); x.put("type", t.type);
                    x.put("amount", t.amount); x.put("note", t.note); x.put("date", t.date);
                    ts.put(x);
                }
            }
            o.put("customers", cs); o.put("transactions", ts);
            getSharedPreferences(PREF, 0).edit().putString("data", o.toString()).apply();
        } catch(Exception e) { e.printStackTrace(); }
    }

    void load() {
        try {
            String s = getSharedPreferences(PREF, 0).getString("data", "");
            if (s.isEmpty()) return;
            JSONObject o = new JSONObject(s);
            JSONArray cs = o.getJSONArray("customers");
            for (int i=0;i<cs.length();i++) {
                JSONObject x = cs.getJSONObject(i);
                Customer c = new Customer();
                c.id = x.getLong("id"); c.name = x.optString("name"); c.phone = x.optString("phone");
                c.address = x.optString("address"); c.note = x.optString("note"); c.createdAt = x.optLong("createdAt", c.id);
                customers.add(c);
            }
            JSONArray ts = o.getJSONArray("transactions");
            for (int i=0;i<ts.length();i++) {
                JSONObject x = ts.getJSONObject(i);
                Tx t = new Tx();
                t.id = x.getLong("id"); t.customerId = x.getLong("customerId"); t.type = x.getString("type");
                t.amount = x.getLong("amount"); t.note = x.optString("note"); t.date = x.getLong("date");
                ArrayList<Tx> arr = transactions.get(t.customerId);
                if (arr == null) arr = new ArrayList<>();
                arr.add(t);
                transactions.put(t.customerId, arr);
            }
        } catch(Exception e) { e.printStackTrace(); }
    }

    Customer findCustomer(long id) {
        for (Customer c : customers) if (c.id == id) return c;
        return null;
    }

    long total(long cid, String type) {
        long s = 0;
        ArrayList<Tx> arr = transactions.get(cid);
        if (arr != null) for (Tx t : arr) if (t.type.equals(type)) s += t.amount;
        return s;
    }

    long balance(long cid) { return total(cid, "GAVE") - total(cid, "RECEIVED"); }

    String balanceText(long b) {
        if (b > 0) return "طلب شما: " + money(b) + " افغانی";
        if (b < 0) return "بدهی شما به مشتری: " + money(-b) + " افغانی";
        return "حساب صاف است";
    }

    int balanceColor(long b) { return b > 0 ? GREEN : b < 0 ? RED : GRAY; }

    String money(long n) {
        return toFa(new DecimalFormat("#,###").format(n).replace(",", "٬"));
    }

    String toFa(String s) {
        return s.replace("0","۰").replace("1","۱").replace("2","۲").replace("3","۳").replace("4","۴")
                .replace("5","۵").replace("6","۶").replace("7","۷").replace("8","۸").replace("9","۹");
    }

    String afghanDate(long millis) {
        Calendar c = Calendar.getInstance();
        c.setTimeInMillis(millis);
        int gy = c.get(Calendar.YEAR);
        int gm = c.get(Calendar.MONTH) + 1;
        int gd = c.get(Calendar.DAY_OF_MONTH);
        int[] j = gregorianToJalali(gy, gm, gd);
        String[] months = {"حمل","ثور","جوزا","سرطان","اسد","سنبله","میزان","عقرب","قوس","جدی","دلو","حوت"};
        String hh = String.format(Locale.US, "%02d:%02d", c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE));
        return toFa(j[2] + " " + months[j[1]-1] + " " + j[0]) + "، ساعت " + toFa(hh);
    }

    int[] gregorianToJalali(int gy, int gm, int gd) {
        int[] gdm = {0,31,59,90,120,151,181,212,243,273,304,334};
        int jy = gy <= 1600 ? 0 : 979;
        gy -= gy <= 1600 ? 621 : 1600;
        int gy2 = gm > 2 ? gy + 1 : gy;
        int days = 365 * gy + (gy2 + 3) / 4 - (gy2 + 99) / 100 + (gy2 + 399) / 400 - 80 + gd + gdm[gm - 1];
        jy += 33 * (days / 12053);
        days %= 12053;
        jy += 4 * (days / 1461);
        days %= 1461;
        if (days > 365) {
            jy += (days - 1) / 365;
            days = (days - 1) % 365;
        }
        int jm = days < 186 ? 1 + days / 31 : 7 + (days - 186) / 30;
        int jd = 1 + (days < 186 ? days % 31 : (days - 186) % 30);
        return new int[]{jy, jm, jd};
    }

    String safe(String s) { return s.replaceAll("[^a-zA-Z0-9آ-ی_-]", "_"); }
    String clean(String s) { return s == null ? "" : s.replace(",", " ").replace("\n", " "); }
    int dp(int v) { return (int)(v * getResources().getDisplayMetrics().density); }
    void toast(String s) { Toast.makeText(this, s, Toast.LENGTH_LONG).show(); }
}
EOF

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

      - name: Set up JDK
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: 17

      - name: Set up Android SDK
        uses: android-actions/setup-android@v3

      - name: Set up Gradle
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: 8.10.2

      - name: Build debug APK
        run: gradle assembleDebug --no-daemon

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: daftar-hesab-moshtari-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
EOF

cat > README.md <<'EOF'
# دفتر حساب مشتری

اپ اندروید آفلاین برای ثبت داد و ستد مشتریان با واحد افغانی و تاریخ هجری شمسی افغانستان.

## نسخه 1.0.0
- افزودن مشتری
- ثبت «دادم» و «گرفتم»
- محاسبه خودکار مانده
- تاریخ شمسی با ماه‌های افغانستان: حمل، ثور، جوزا...
- خروجی CSV متنی برای هر مشتری
- ساخت APK با GitHub Actions

شناسه برنامه: `com.daadosetad.app`
EOF

git add .
git commit -m "Initial Android APK project for Daftar Hesab Moshtari" || true
git push origin main

echo ""
echo "تمام شد."
echo "حالا بروید GitHub > Actions > Build APK"
echo "بعد از سبز شدن، داخل آخرین اجرا از بخش Artifacts فایل daftar-hesab-moshtari-debug-apk را دانلود کنید."
