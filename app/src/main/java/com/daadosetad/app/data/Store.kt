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
