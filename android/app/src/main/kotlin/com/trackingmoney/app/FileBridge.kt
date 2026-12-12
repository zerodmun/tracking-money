package com.trackingmoney.app

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

class FileBridge(private val activity: Activity) : MethodChannel.MethodCallHandler {
    companion object {
        const val REQ_PICK_SPREADSHEET = 4101
        const val REQ_CREATE_DOCUMENT = 4102
    }

    private var pendingPickResult: MethodChannel.Result? = null
    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveBytes: ByteArray? = null

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "pickSpreadsheet" -> {
                if (pendingPickResult != null) {
                    result.error("BUSY", "Another file picker request is active", null)
                    return
                }
                pendingPickResult = result
                val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = "*/*"
                    putExtra(
                        Intent.EXTRA_MIME_TYPES,
                        arrayOf(
                            "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                            "text/csv",
                            "text/comma-separated-values",
                            "application/csv",
                            "text/plain"
                        )
                    )
                }
                activity.startActivityForResult(intent, REQ_PICK_SPREADSHEET)
            }

            "saveFileToUserLocation" -> {
                if (pendingSaveResult != null) {
                    result.error("BUSY", "Another save request is active", null)
                    return
                }
                val fileName = call.argument<String>("fileName") ?: "tracking_money_export.xlsx"
                val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                val bytes = call.argument<ByteArray>("bytes")
                if (bytes == null) {
                    result.error("INVALID_ARGS", "Missing file bytes", null)
                    return
                }
                pendingSaveResult = result
                pendingSaveBytes = bytes
                val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = mimeType
                    putExtra(Intent.EXTRA_TITLE, fileName)
                }
                activity.startActivityForResult(intent, REQ_CREATE_DOCUMENT)
            }

            "shareFile" -> {
                try {
                    val fileName = call.argument<String>("fileName") ?: "export.csv"
                    val mimeType = call.argument<String>("mimeType") ?: "text/csv"
                    val bytes = call.argument<ByteArray>("bytes")
                        ?: throw IllegalArgumentException("Missing file bytes")
                    val exportsDir = File(activity.cacheDir, "exports").apply { mkdirs() }
                    val outFile = File(exportsDir, fileName)
                    outFile.writeBytes(bytes)
                    val uri = FileProvider.getUriForFile(
                        activity,
                        "${activity.packageName}.fileprovider",
                        outFile
                    )
                    val shareIntent = Intent(Intent.ACTION_SEND).apply {
                        type = mimeType
                        putExtra(Intent.EXTRA_STREAM, uri)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    }
                    activity.startActivity(Intent.createChooser(shareIntent, "Bagikan $fileName"))
                    result.success(outFile.absolutePath)
                } catch (e: Exception) {
                    result.error("SHARE_ERROR", e.message ?: e.toString(), null)
                }
            }

            else -> result.notImplemented()
        }
    }

    fun handleActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode == REQ_PICK_SPREADSHEET) {
            val callback = pendingPickResult ?: return false
            pendingPickResult = null
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                callback.success(null)
                return true
            }
            val uri = data.data!!
            try {
                val fileName = resolveFileName(uri) ?: "imported_file"
                val bytes = activity.contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    ?: throw IllegalStateException("Cannot read selected file")
                callback.success(mapOf("name" to fileName, "bytes" to bytes))
            } catch (e: Exception) {
                callback.error("READ_ERROR", e.message ?: e.toString(), null)
            }
            return true
        }

        if (requestCode == REQ_CREATE_DOCUMENT) {
            val callback = pendingSaveResult ?: return false
            val bytes = pendingSaveBytes
            pendingSaveResult = null
            pendingSaveBytes = null
            if (resultCode != Activity.RESULT_OK || data?.data == null || bytes == null) {
                callback.success(null)
                return true
            }
            val uri = data.data!!
            try {
                activity.contentResolver.openOutputStream(uri)?.use { it.write(bytes) }
                    ?: throw IllegalStateException("Cannot open destination file")
                callback.success(resolveFileName(uri) ?: uri.toString())
            } catch (e: Exception) {
                callback.error("WRITE_ERROR", e.message ?: e.toString(), null)
            }
            return true
        }

        return false
    }

    private fun resolveFileName(uri: Uri): String? {
        activity.contentResolver.query(uri, null, null, null, null)?.use { cursor ->
            val nameIdx = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (nameIdx >= 0 && cursor.moveToFirst()) {
                return cursor.getString(nameIdx)
            }
        }
        return uri.lastPathSegment
    }
}
