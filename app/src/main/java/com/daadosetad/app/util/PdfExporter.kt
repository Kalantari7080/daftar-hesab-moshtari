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
