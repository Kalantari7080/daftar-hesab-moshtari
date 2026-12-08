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
