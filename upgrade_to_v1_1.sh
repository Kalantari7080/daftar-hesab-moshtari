#!/usr/bin/env bash
set -e

echo "شروع ارتقا به نسخه گرافیکی 1.1.0..."

rm -rf app/src/main/java app/src/main/res build.gradle settings.gradle app/build.gradle

mkdir -p app/src/main/java/com/daadosetad/app
mkdir -p app/src/main/java/com/daadosetad/app/data
mkdir -p app/src/main/java/com/daadosetad/app/ui
mkdir -p app/src/main/java/com/daadosetad/app/util
mkdir -p app/src/main/res/values
mkdir -p app/src/main/res/xml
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
    id "org.jetbrains.kotlin.android" version "2.0.21" apply false
    id "org.jetbrains.kotlin.plugin.compose" version "2.0.21" apply false
}
EOF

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

cat > app/src/main/AndroidManifest.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <application
        android:allowBackup="false"
        android:label="دفتر حساب مشتری"
        android:supportsRtl="true"
        android:theme="@style/AppTheme">

        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="com.daadosetad.app.provider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>

        <activity
            android:name=".MainActivity"
            android:exported="true"
            android:screenOrientation="portrait"
            android:windowSoftInputMode="adjustResize">
            <intent-filter>
                <action android:name="android.intent.action.MAIN"/>
                <category android:name="android.intent.category.LAUNCHER"/>
            </intent-filter>
        </activity>

    </application>
</manifest>
EOF

cat > app/src/main/res/values/styles.xml <<'EOF'
<resources>
    <style name="AppTheme" parent="android:style/Theme.Material.Light.NoActionBar">
        <item name="android:fontFamily">sans</item>
        <item name="android:windowLightStatusBar">false</item>
        <item name="android:navigationBarColor">#F3F8FD</item>
        <item name="android:colorAccent">#00A6A6</item>
    </style>
</resources>
EOF

cat > app/src/main/res/xml/file_paths.xml <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <cache-path name="cache" path="." />
    <files-path name="files" path="." />
</paths>
EOF

cat > app/src/main/java/com/daadosetad/app/data/Models.kt <<'EOF'
package com.daadosetad.app.data

data class Customer(
    val id: Long,
    val name: String,
    val phone: String = "",
    val address: String = "",
    val note: String = "",
    val createdAt: Long = System.currentTimeMillis()
)

enum class TxType { GAVE, RECEIVED }

data class Tx(
    val id: Long,
    val customerId: Long,
    val type: TxType,
    val amount: Long,
    val note: String = "",
    val date: Long = System.currentTimeMillis()
)
EOF

cat > app/src/main/java/com/daadosetad/app/data/Store.kt <<'EOF'
package com.daadosetad.app.data

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject

class Store(private val context: Context) {
    private val prefs = context.getSharedPreferences("daftar_hesab_data", Context.MODE_PRIVATE)

    var customers: MutableList<Customer> = mutableListOf()
        private set

    var transactions: MutableList<Tx> = mutableListOf()
        private set

    init {
        load()
    }

    fun addCustomer(name: String, phone: String, address: String, note: String): Customer {
        val c = Customer(
            id = System.currentTimeMillis(),
            name = name,
            phone = phone,
            address = address,
            note = note
        )
        customers.add(0, c)
        save()
        return c
    }

    fun deleteCustomer(customerId: Long) {
        customers.removeAll { it.id == customerId }
        transactions.removeAll { it.customerId == customerId }
        save()
    }

    fun addTx(customerId: Long, type: TxType, amount: Long, note: String): Tx {
        val tx = Tx(
            id = System.currentTimeMillis(),
            customerId = customerId,
            type = type,
            amount = amount,
            note = note,
            date = System.currentTimeMillis()
        )
        transactions.add(0, tx)
        save()
        return tx
    }

    fun deleteTx(txId: Long) {
        transactions.removeAll { it.id == txId }
        save()
    }

    fun customer(id: Long): Customer? = customers.firstOrNull { it.id == id }

    fun txFor(customerId: Long): List<Tx> =
        transactions.filter { it.customerId == customerId }.sortedByDescending { it.date }

    fun total(customerId: Long, type: TxType): Long =
        transactions.filter { it.customerId == customerId && it.type == type }.sumOf { it.amount }

    fun balance(customerId: Long): Long =
        total(customerId, TxType.GAVE) - total(customerId, TxType.RECEIVED)

    fun totalAll(type: TxType): Long =
        transactions.filter { it.type == type }.sumOf { it.amount }

    fun save() {
        val root = JSONObject()
        val cs = JSONArray()
        customers.forEach {
            val o = JSONObject()
            o.put("id", it.id)
            o.put("name", it.name)
            o.put("phone", it.phone)
            o.put("address", it.address)
            o.put("note", it.note)
            o.put("createdAt", it.createdAt)
            cs.put(o)
        }

        val ts = JSONArray()
        transactions.forEach {
            val o = JSONObject()
            o.put("id", it.id)
            o.put("customerId", it.customerId)
            o.put("type", if (it.type == TxType.GAVE) "GAVE" else "RECEIVED")
            o.put("amount", it.amount)
            o.put("note", it.note)
            o.put("date", it.date)
            ts.put(o)
        }

        root.put("customers", cs)
        root.put("transactions", ts)
        prefs.edit().putString("data", root.toString()).apply()
    }

    private fun load() {
        customers = mutableListOf()
        transactions = mutableListOf()

        val raw = prefs.getString("data", "") ?: ""
        if (raw.isBlank()) return

        try {
            val root = JSONObject(raw)
            val cs = root.optJSONArray("customers") ?: JSONArray()
            for (i in 0 until cs.length()) {
                val o = cs.getJSONObject(i)
                customers.add(
                    Customer(
                        id = o.optLong("id"),
                        name = o.optString("name"),
                        phone = o.optString("phone"),
                        address = o.optString("address"),
                        note = o.optString("note"),
                        createdAt = o.optLong("createdAt", o.optLong("id"))
                    )
                )
            }

            val ts = root.optJSONArray("transactions") ?: JSONArray()
            for (i in 0 until ts.length()) {
                val o = ts.getJSONObject(i)
                transactions.add(
                    Tx(
                        id = o.optLong("id"),
                        customerId = o.optLong("customerId"),
                        type = if (o.optString("type") == "RECEIVED") TxType.RECEIVED else TxType.GAVE,
                        amount = o.optLong("amount"),
                        note = o.optString("note"),
                        date = o.optLong("date")
                    )
                )
            }
        } catch (_: Exception) {
        }
    }
}
EOF

cat > app/src/main/java/com/daadosetad/app/util/AfghanDate.kt <<'EOF'
package com.daadosetad.app.util

import java.text.DecimalFormat
import java.util.Calendar
import java.util.Locale

object AfghanDate {
    private val months = arrayOf(
        "حمل", "ثور", "جوزا", "سرطان", "اسد", "سنبله",
        "میزان", "عقرب", "قوس", "جدی", "دلو", "حوت"
    )

    fun format(millis: Long, withTime: Boolean = true): String {
        val c = Calendar.getInstance()
        c.timeInMillis = millis
        val jy = gregorianToJalali(
            c.get(Calendar.YEAR),
            c.get(Calendar.MONTH) + 1,
            c.get(Calendar.DAY_OF_MONTH)
        )
        val date = "${jy[2]} ${months[jy[1] - 1]} ${jy[0]}"
        if (!withTime) return fa(date)
        val time = String.format(Locale.US, "%02d:%02d", c.get(Calendar.HOUR_OF_DAY), c.get(Calendar.MINUTE))
        return fa("$date، ساعت $time")
    }

    fun money(amount: Long): String {
        val f = DecimalFormat("#,###").format(amount).replace(",", "٬")
        return fa(f)
    }

    fun fa(s: String): String {
        return s
            .replace("0", "۰")
            .replace("1", "۱")
            .replace("2", "۲")
            .replace("3", "۳")
            .replace("4", "۴")
            .replace("5", "۵")
            .replace("6", "۶")
            .replace("7", "۷")
            .replace("8", "۸")
            .replace("9", "۹")
    }

    private fun gregorianToJalali(gy0: Int, gm: Int, gd: Int): IntArray {
        val gdm = intArrayOf(0,31,59,90,120,151,181,212,243,273,304,334)
        var gy = gy0
        var jy = if (gy <= 1600) 0 else 979
        gy -= if (gy <= 1600) 621 else 1600
        val gy2 = if (gm > 2) gy + 1 else gy
        var days = 365 * gy + (gy2 + 3) / 4 - (gy2 + 99) / 100 + (gy2 + 399) / 400 - 80 + gd + gdm[gm - 1]
        jy += 33 * (days / 12053)
        days %= 12053
        jy += 4 * (days / 1461)
        days %= 1461
        if (days > 365) {
            jy += (days - 1) / 365
            days = (days - 1) % 365
        }
        val jm = if (days < 186) 1 + days / 31 else 7 + (days - 186) / 30
        val jd = 1 + if (days < 186) days % 31 else (days - 186) % 30
        return intArrayOf(jy, jm, jd)
    }
}
EOF

cat > app/src/main/java/com/daadosetad/app/util/PdfExporter.kt <<'EOF'
package com.daadosetad.app.util

import android.content.Context
import android.content.Intent
import androidx.core.content.FileProvider
import com.daadosetad.app.data.Customer
import com.daadosetad.app.data.Tx
import com.daadosetad.app.data.TxType
import java.io.File
import java.io.FileOutputStream

object PdfExporter {
    fun createAndShare(context: Context, customer: Customer, txs: List<Tx>, totalGave: Long, totalReceived: Long) {
        val file = createSimplePdf(context, customer, txs, totalGave, totalReceived)
        val uri = FileProvider.getUriForFile(context, "${context.packageName}.provider", file)
        val intent = Intent(Intent.ACTION_SEND).apply {
            type = "application/pdf"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, "صورت حساب ${customer.name}")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        context.startActivity(Intent.createChooser(intent, "ارسال PDF"))
    }

    private fun createSimplePdf(context: Context, customer: Customer, txs: List<Tx>, totalGave: Long, totalReceived: Long): File {
        val dir = File(context.cacheDir, "pdf")
        dir.mkdirs()
        val file = File(dir, "hesab_${customer.id}.pdf")

        val balance = totalGave - totalReceived
        val lines = mutableListOf<String>()
        lines.add("Daftar Hesab Moshtari")
        lines.add("Customer: ${customer.name}")
        if (customer.phone.isNotBlank()) lines.add("Phone: ${customer.phone}")
        lines.add("Created: ${AfghanDate.format(System.currentTimeMillis())}")
        lines.add("")
        lines.add("Transactions:")
        txs.forEach {
            val type = if (it.type == TxType.GAVE) "Dadam" else "Gereftam"
            lines.add("${AfghanDate.format(it.date)} | $type | ${it.amount} AFN | ${it.note}")
        }
        lines.add("")
        lines.add("Total Dadam: $totalGave AFN")
        lines.add("Total Gereftam: $totalReceived AFN")
        lines.add("Balance: $balance AFN")

        writePdf(file, lines)
        return file
    }

    private fun esc(s: String): String = s.replace("\\", "\\\\").replace("(", "\\(").replace(")", "\\)")

    private fun writePdf(file: File, lines: List<String>) {
        val objects = ArrayList<String>()
        objects.add("<< /Type /Catalog /Pages 2 0 R >>")
        objects.add("<< /Type /Pages /Kids [3 0 R] /Count 1 >>")
        objects.add("<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>")
        objects.add("<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>")

        val content = StringBuilder()
        content.append("BT\n/F1 12 Tf\n50 800 Td\n")
        lines.take(42).forEachIndexed { index, line ->
            if (index > 0) content.append("0 -18 Td\n")
            content.append("(").append(esc(line)).append(") Tj\n")
        }
        content.append("ET")
        val stream = content.toString()
        objects.add("<< /Length ${stream.toByteArray(Charsets.ISO_8859_1).size} >>\nstream\n$stream\nendstream")

        val out = StringBuilder()
        val offsets = ArrayList<Int>()
        out.append("%PDF-1.4\n")
        for (i in objects.indices) {
            offsets.add(out.toString().toByteArray(Charsets.ISO_8859_1).size)
            out.append("${i + 1} 0 obj\n${objects[i]}\nendobj\n")
        }
        val xref = out.toString().toByteArray(Charsets.ISO_8859_1).size
        out.append("xref\n0 ${objects.size + 1}\n")
        out.append("0000000000 65535 f \n")
        offsets.forEach { out.append(String.format("%010d 00000 n \n", it)) }
        out.append("trailer\n<< /Size ${objects.size + 1} /Root 1 0 R >>\n")
        out.append("startxref\n$xref\n%%EOF")

        FileOutputStream(file).use { it.write(out.toString().toByteArray(Charsets.ISO_8859_1)) }
    }
}
EOF

cat > app/src/main/java/com/daadosetad/app/ui/AppUi.kt <<'EOF'
package com.daadosetad.app.ui

import android.app.Activity
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.*
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.AccountBalanceWallet
import androidx.compose.material.icons.filled.Add
import androidx.compose.material.icons.filled.Delete
import androidx.compose.material.icons.filled.Description
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Search
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.SouthWest
import androidx.compose.material.icons.filled.West
import androidx.compose.material.icons.filled.ArrowBack
import androidx.compose.material.icons.filled.NorthEast
import androidx.compose.material3.*
import androidx.compose.runtime.*
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.daadosetad.app.data.Customer
import com.daadosetad.app.data.Store
import com.daadosetad.app.data.Tx
import com.daadosetad.app.data.TxType
import com.daadosetad.app.util.AfghanDate
import com.daadosetad.app.util.PdfExporter

private val Blue = Color(0xFF1565C0)
private val BlueDark = Color(0xFF0D47A1)
private val Teal = Color(0xFF00A6A6)
private val Bg = Color(0xFFF3F8FD)
private val Green = Color(0xFF2E7D32)
private val Red = Color(0xFFC62828)
private val Orange = Color(0xFFF57C00)
private val SoftText = Color(0xFF607D8B)

@Composable
fun AppRoot(store: Store) {
    var screen by remember { mutableStateOf("home") }
    var selectedId by remember { mutableStateOf<Long?>(null) }
    var version by remember { mutableIntStateOf(0) }

    fun refresh() { version++ }

    MaterialTheme(
        colorScheme = lightColorScheme(
            primary = Blue,
            secondary = Teal,
            background = Bg,
            surface = Color.White
        )
    ) {
        CompositionLocalProvider {
            when (screen) {
                "detail" -> {
                    val c = selectedId?.let { store.customer(it) }
                    if (c == null) {
                        screen = "home"
                    } else {
                        DetailScreen(
                            customer = c,
                            store = store,
                            tick = version,
                            onBack = { screen = "home" },
                            onChanged = { refresh() }
                        )
                    }
                }
                else -> HomeScreen(
                    store = store,
                    tick = version,
                    onCustomer = { selectedId = it; screen = "detail" },
                    onChanged = { refresh() }
                )
            }
        }
    }
}

@Composable
private fun HomeScreen(
    store: Store,
    tick: Int,
    onCustomer: (Long) -> Unit,
    onChanged: () -> Unit
) {
    var showAdd by remember { mutableStateOf(false) }
    var query by remember { mutableStateOf("") }
    var showSettings by remember { mutableStateOf(false) }

    val customers = store.customers.filter {
        query.isBlank() || it.name.contains(query, true) || it.phone.contains(query, true)
    }

    Scaffold(
        containerColor = Bg,
        bottomBar = {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Bg)
                    .padding(bottom = 6.dp, top = 2.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    "ارائه‌دهنده این برنامه: Sadeq Kalantari",
                    color = Color(0xFF78909C),
                    fontSize = 11.sp
                )
            }
        },
        floatingActionButton = {
            FloatingActionButton(
                onClick = { showAdd = true },
                containerColor = Teal,
                contentColor = Color.White
            ) {
                Icon(Icons.Default.Add, null)
            }
        }
    ) { pad ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(pad)
        ) {
            Header(
                totalGave = store.totalAll(TxType.GAVE),
                totalReceived = store.totalAll(TxType.RECEIVED),
                count = store.customers.size,
                onSettings = { showSettings = true }
            )

            SearchBox(query) { query = it }

            if (customers.isEmpty()) {
                EmptyState()
            } else {
                LazyColumn(
                    contentPadding = PaddingValues(start = 14.dp, end = 14.dp, bottom = 90.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(customers, key = { it.id }) { c ->
                        CustomerCard(c, store.balance(c.id), store.txFor(c.id).firstOrNull()) {
                            onCustomer(c.id)
                        }
                    }
                }
            }
        }
    }

    if (showAdd) {
        AddCustomerDialog(
            onDismiss = { showAdd = false },
            onSave = { name, phone, address, note ->
                val c = store.addCustomer(name, phone, address, note)
                showAdd = false
                onChanged()
                onCustomer(c.id)
            }
        )
    }

    if (showSettings) {
        AlertDialog(
            onDismissRequest = { showSettings = false },
            title = { Text("تنظیمات") },
            text = {
                Text(
                    "نسخه 1.1.0\n\nقفل برنامه و Google Drive در نسخه بعدی فعال می‌شود.\nاین نسخه گرافیکی، آفلاین و دارای خروجی PDF است.",
                    textAlign = TextAlign.Right
                )
            },
            confirmButton = {
                TextButton(onClick = { showSettings = false }) { Text("باشه") }
            }
        )
    }
}

@Composable
private fun Header(totalGave: Long, totalReceived: Long, count: Int, onSettings: () -> Unit) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .background(
                Brush.linearGradient(listOf(BlueDark, Blue, Teal))
            )
            .padding(start = 16.dp, end = 16.dp, top = 30.dp, bottom = 18.dp)
    ) {
        Column {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Column(modifier = Modifier.weight(1f)) {
                    Text(
                        "دفتر حساب مشتری",
                        color = Color.White,
                        fontSize = 25.sp,
                        fontWeight = FontWeight.Bold
                    )
                    Text(
                        "ثبت داد و ستد به افغانی، با تاریخ شمسی افغانستان",
                        color = Color.White.copy(alpha = .88f),
                        fontSize = 12.sp
                    )
                }
                IconButton(onClick = onSettings) {
                    Icon(Icons.Default.Settings, null, tint = Color.White)
                }
            }

            Spacer(Modifier.height(16.dp))

            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                SummaryCard("کل دادم", AfghanDate.money(totalGave), "افغانی", Orange, Modifier.weight(1f))
                SummaryCard("کل گرفتم", AfghanDate.money(totalReceived), "افغانی", Green, Modifier.weight(1f))
                SummaryCard("مشتری‌ها", AfghanDate.fa(count.toString()), "نفر", Blue, Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun SummaryCard(title: String, value: String, unit: String, color: Color, modifier: Modifier) {
    Card(
        modifier = modifier,
        shape = RoundedCornerShape(18.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White.copy(alpha = .95f))
    ) {
        Column(Modifier.padding(10.dp), horizontalAlignment = Alignment.End) {
            Text(title, color = SoftText, fontSize = 11.sp)
            Text(value, color = color, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            Text(unit, color = SoftText, fontSize = 10.sp)
        }
    }
}

@Composable
private fun SearchBox(value: String, onChange: (String) -> Unit) {
    OutlinedTextField(
        value = value,
        onValueChange = onChange,
        modifier = Modifier
            .fillMaxWidth()
            .padding(14.dp),
        placeholder = { Text("جست‌وجوی مشتری...") },
        leadingIcon = { Icon(Icons.Default.Search, null) },
        singleLine = true,
        shape = RoundedCornerShape(18.dp),
        colors = OutlinedTextFieldDefaults.colors(
            focusedBorderColor = Teal,
            unfocusedBorderColor = Color(0xFFD5E6F3),
            focusedContainerColor = Color.White,
            unfocusedContainerColor = Color.White
        )
    )
}

@Composable
private fun CustomerCard(c: Customer, balance: Long, last: Tx?, onClick: () -> Unit) {
    val color = when {
        balance > 0 -> Green
        balance < 0 -> Red
        else -> Blue
    }
    val text = when {
        balance > 0 -> "طلب شما: ${AfghanDate.money(balance)} افغانی"
        balance < 0 -> "بدهی شما به مشتری: ${AfghanDate.money(-balance)} افغانی"
        else -> "حساب صاف است"
    }

    Card(
        modifier = Modifier
            .fillMaxWidth()
            .shadow(3.dp, RoundedCornerShape(22.dp))
            .clickable { onClick() },
        shape = RoundedCornerShape(22.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White)
    ) {
        Row(
            Modifier.padding(14.dp),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Surface(
                shape = RoundedCornerShape(16.dp),
                color = color.copy(alpha = .12f),
                modifier = Modifier.size(48.dp)
            ) {
                Icon(Icons.Default.Person, null, tint = color, modifier = Modifier.padding(12.dp))
            }
            Spacer(Modifier.width(12.dp))
            Column(Modifier.weight(1f), horizontalAlignment = Alignment.End) {
                Text(c.name, fontWeight = FontWeight.Bold, fontSize = 18.sp, color = Color(0xFF102A43))
                if (last != null) {
                    Text("آخرین دادوستد: ${AfghanDate.format(last.date, false)}", color = SoftText, fontSize = 12.sp)
                } else {
                    Text("هنوز دادوستدی ندارد", color = SoftText, fontSize = 12.sp)
                }
                Text(text, color = color, fontWeight = FontWeight.Bold, fontSize = 14.sp)
            }
        }
    }
}

@Composable
private fun EmptyState() {
    Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
        Column(horizontalAlignment = Alignment.CenterHorizontally) {
            Icon(Icons.Default.AccountBalanceWallet, null, tint = Teal, modifier = Modifier.size(68.dp))
            Text("هنوز مشتری ثبت نشده است", color = Color(0xFF102A43), fontSize = 17.sp, fontWeight = FontWeight.Bold)
            Text("روی دکمه + بزنید و اولین مشتری را اضافه کنید", color = SoftText, fontSize = 13.sp)
        }
    }
}

@Composable
private fun DetailScreen(
    customer: Customer,
    store: Store,
    tick: Int,
    onBack: () -> Unit,
    onChanged: () -> Unit
) {
    val context = LocalContext.current
    var addType by remember { mutableStateOf<TxType?>(null) }
    var txToDelete by remember { mutableStateOf<Tx?>(null) }
    var confirmDeleteCustomer by remember { mutableStateOf(false) }

    val txs = store.txFor(customer.id)
    val gave = store.total(customer.id, TxType.GAVE)
    val received = store.total(customer.id, TxType.RECEIVED)
    val balance = gave - received

    Scaffold(
        containerColor = Bg,
        topBar = {
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(Brush.horizontalGradient(listOf(BlueDark, Blue, Teal)))
                    .padding(top = 26.dp, bottom = 10.dp, start = 8.dp, end = 8.dp)
            ) {
                Row(verticalAlignment = Alignment.CenterVertically) {
                    IconButton(onClick = onBack) {
                        Icon(Icons.Default.ArrowBack, null, tint = Color.White)
                    }
                    Column(Modifier.weight(1f), horizontalAlignment = Alignment.End) {
                        Text(customer.name, color = Color.White, fontSize = 22.sp, fontWeight = FontWeight.Bold)
                        Text(balanceLabel(balance), color = Color.White.copy(alpha = .9f), fontSize = 13.sp)
                    }
                    IconButton(onClick = {
                        PdfExporter.createAndShare(context, customer, txs, gave, received)
                    }) {
                        Icon(Icons.Default.Description, null, tint = Color.White)
                    }
                }
            }
        }
    ) { pad ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(pad)
        ) {
            AccountSummary(gave, received, balance)

            Row(
                Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 14.dp),
                horizontalArrangement = Arrangement.spacedBy(10.dp)
            ) {
                Button(
                    onClick = { addType = TxType.GAVE },
                    modifier = Modifier.weight(1f).height(54.dp),
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = Orange)
                ) {
                    Icon(Icons.Default.NorthEast, null)
                    Spacer(Modifier.width(6.dp))
                    Text("+ دادم", fontWeight = FontWeight.Bold)
                }
                Button(
                    onClick = { addType = TxType.RECEIVED },
                    modifier = Modifier.weight(1f).height(54.dp),
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(containerColor = Green)
                ) {
                    Icon(Icons.Default.SouthWest, null)
                    Spacer(Modifier.width(6.dp))
                    Text("+ گرفتم", fontWeight = FontWeight.Bold)
                }
            }

            Spacer(Modifier.height(8.dp))

            if (txs.isEmpty()) {
                Box(Modifier.fillMaxSize(), contentAlignment = Alignment.Center) {
                    Text("هنوز دادوستدی برای این مشتری ثبت نشده است", color = SoftText)
                }
            } else {
                LazyColumn(
                    contentPadding = PaddingValues(14.dp),
                    verticalArrangement = Arrangement.spacedBy(10.dp)
                ) {
                    items(txs, key = { it.id }) { tx ->
                        TxCard(tx) { txToDelete = tx }
                    }
                }
            }
        }
    }

    addType?.let { type ->
        AddTxDialog(
            type = type,
            onDismiss = { addType = null },
            onSave = { amount, note ->
                store.addTx(customer.id, type, amount, note)
                addType = null
                onChanged()
            }
        )
    }

    txToDelete?.let { tx ->
        AlertDialog(
            onDismissRequest = { txToDelete = null },
            title = { Text("حذف دادوستد") },
            text = { Text("آیا مطمئن هستید این مورد حذف شود؟") },
            confirmButton = {
                TextButton(onClick = {
                    store.deleteTx(tx.id)
                    txToDelete = null
                    onChanged()
                }) { Text("حذف", color = Red) }
            },
            dismissButton = {
                TextButton(onClick = { txToDelete = null }) { Text("انصراف") }
            }
        )
    }
}

@Composable
private fun AccountSummary(gave: Long, received: Long, balance: Long) {
    Card(
        Modifier
            .fillMaxWidth()
            .padding(14.dp),
        shape = RoundedCornerShape(24.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White)
    ) {
        Column(Modifier.padding(16.dp), horizontalAlignment = Alignment.End) {
            Text(
                balanceLabel(balance),
                color = when {
                    balance > 0 -> Green
                    balance < 0 -> Red
                    else -> Blue
                },
                fontSize = 21.sp,
                fontWeight = FontWeight.Bold
            )
            Spacer(Modifier.height(12.dp))
            Row(horizontalArrangement = Arrangement.spacedBy(10.dp)) {
                MiniAmount("مجموع دادم", gave, Orange, Modifier.weight(1f))
                MiniAmount("مجموع گرفتم", received, Green, Modifier.weight(1f))
            }
        }
    }
}

@Composable
private fun MiniAmount(label: String, amount: Long, color: Color, modifier: Modifier) {
    Surface(modifier = modifier, shape = RoundedCornerShape(16.dp), color = color.copy(alpha = .09f)) {
        Column(Modifier.padding(12.dp), horizontalAlignment = Alignment.End) {
            Text(label, color = SoftText, fontSize = 12.sp)
            Text("${AfghanDate.money(amount)} افغانی", color = color, fontWeight = FontWeight.Bold)
        }
    }
}

@Composable
private fun TxCard(tx: Tx, onDelete: () -> Unit) {
    val isGave = tx.type == TxType.GAVE
    val color = if (isGave) Orange else Green
    val title = if (isGave) "دادم" else "گرفتم"
    Card(
        Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(20.dp),
        colors = CardDefaults.cardColors(containerColor = Color.White)
    ) {
        Row(Modifier.padding(14.dp), verticalAlignment = Alignment.CenterVertically) {
            IconButton(onClick = onDelete) {
                Icon(Icons.Default.Delete, null, tint = SoftText)
            }
            Column(Modifier.weight(1f), horizontalAlignment = Alignment.End) {
                Text("$title  ${AfghanDate.money(tx.amount)} افغانی", color = color, fontSize = 17.sp, fontWeight = FontWeight.Bold)
                Text(AfghanDate.format(tx.date), color = SoftText, fontSize = 12.sp)
                if (tx.note.isNotBlank()) Text(tx.note, color = Color(0xFF455A64), fontSize = 13.sp)
            }
        }
    }
}

@Composable
private fun AddCustomerDialog(
    onDismiss: () -> Unit,
    onSave: (String, String, String, String) -> Unit
) {
    var name by remember { mutableStateOf("") }
    var phone by remember { mutableStateOf("") }
    var address by remember { mutableStateOf("") }
    var note by remember { mutableStateOf("") }

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text("افزودن مشتری", fontWeight = FontWeight.Bold) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                AppField(name, { name = it }, "نام مشتری *", KeyboardType.Text)
                AppField(phone, { phone = it }, "شماره تماس", KeyboardType.Phone)
                AppField(address, { address = it }, "آدرس", KeyboardType.Text)
                AppField(note, { note = it }, "توضیحات", KeyboardType.Text)
            }
        },
        confirmButton = {
            TextButton(
                onClick = {
                    if (name.trim().isNotEmpty()) onSave(name.trim(), phone.trim(), address.trim(), note.trim())
                }
            ) { Text("ذخیره") }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("انصراف") }
        }
    )
}

@Composable
private fun AddTxDialog(
    type: TxType,
    onDismiss: () -> Unit,
    onSave: (Long, String) -> Unit
) {
    var amount by remember { mutableStateOf("") }
    var note by remember { mutableStateOf("") }
    val title = if (type == TxType.GAVE) "ثبت دادم" else "ثبت گرفتم"
    val color = if (type == TxType.GAVE) Orange else Green

    AlertDialog(
        onDismissRequest = onDismiss,
        title = { Text(title, color = color, fontWeight = FontWeight.Bold) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                AppField(
                    value = amount,
                    onChange = { amount = it.filter { ch -> ch.isDigit() } },
                    label = "مبلغ به افغانی *",
                    keyboard = KeyboardType.Number
                )
                if (amount.isNotBlank()) {
                    Text("${AfghanDate.money(amount.toLongOrNull() ?: 0)} افغانی", color = color, fontWeight = FontWeight.Bold)
                }
                Surface(shape = RoundedCornerShape(14.dp), color = Bg) {
                    Text(
                        "تاریخ ثبت: ${AfghanDate.format(System.currentTimeMillis())}",
                        modifier = Modifier.fillMaxWidth().padding(10.dp),
                        textAlign = TextAlign.Right,
                        color = SoftText
                    )
                }
                AppField(note, { note = it }, "توضیحات", KeyboardType.Text)
            }
        },
        confirmButton = {
            TextButton(onClick = {
                val a = amount.toLongOrNull() ?: 0
                if (a > 0) onSave(a, note.trim())
            }) { Text("ثبت") }
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("انصراف") }
        }
    )
}

@Composable
private fun AppField(
    value: String,
    onChange: (String) -> Unit,
    label: String,
    keyboard: KeyboardType
) {
    OutlinedTextField(
        value = value,
        onValueChange = onChange,
        label = { Text(label) },
        singleLine = keyboard != KeyboardType.Text,
        keyboardOptions = KeyboardOptions(keyboardType = keyboard),
        modifier = Modifier.fillMaxWidth(),
        shape = RoundedCornerShape(16.dp),
        colors = OutlinedTextFieldDefaults.colors(
            focusedBorderColor = Teal,
            focusedContainerColor = Color.White,
            unfocusedContainerColor = Color.White
        )
    )
}

private fun balanceLabel(balance: Long): String {
    return when {
        balance > 0 -> "طلب شما: ${AfghanDate.money(balance)} افغانی"
        balance < 0 -> "بدهی شما به مشتری: ${AfghanDate.money(-balance)} افغانی"
        else -> "حساب صاف است"
    }
}
EOF

cat > app/src/main/java/com/daadosetad/app/MainActivity.kt <<'EOF'
package com.daadosetad.app

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import com.daadosetad.app.data.Store
import com.daadosetad.app.ui.AppRoot

class MainActivity : ComponentActivity() {
    private lateinit var store: Store

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        store = Store(this)
        setContent {
            AppRoot(store)
        }
    }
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

cat > README.md <<'EOF'
# دفتر حساب مشتری

اپ اندروید آفلاین برای ثبت داد و ستد مشتریان با واحد افغانی و تاریخ هجری شمسی افغانستان.

## نسخه 1.1.0
- ظاهر گرافیکی جدید با Kotlin و Jetpack Compose
- صفحه اصلی رنگی با خلاصه حساب‌ها
- افزودن مشتری
- ثبت جداگانه «دادم» و «گرفتم»
- محاسبه خودکار مانده هر مشتری
- تاریخ شمسی افغانستان با ماه‌های حمل، ثور، جوزا، سرطان، اسد، سنبله، میزان، عقرب، قوس، جدی، دلو، حوت
- خروجی PDF برای هر مشتری
- نوشته پایین صفحه اصلی: ارائه‌دهنده این برنامه: Sadeq Kalantari

شناسه دائمی برنامه: `com.daadosetad.app`
EOF

cat > .gitignore <<'EOF'
.gradle/
build/
app/build/
local.properties
*.log
*.logbash
EOF

git rm -f --cached setup.log setup.logbash 2>/dev/null || true
rm -f setup.log setup.logbash

git add .
git commit -m "Upgrade to Kotlin Compose graphical v1.1.0 with PDF export" || true
git push origin main

echo ""
echo "تمام شد."
echo "حالا بروید GitHub > Actions > Build APK"
echo "بعد از سبز شدن، از Artifacts فایل daftar-hesab-moshtari-v1-1-debug-apk را دانلود کنید."
