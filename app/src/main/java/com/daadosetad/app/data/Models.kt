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
