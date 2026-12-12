package com.trackingmoney.app

import android.content.Context
import android.database.Cursor
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteStatement
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class SqliteBridge(private val context: Context) : MethodChannel.MethodCallHandler {
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private val openDatabases = HashMap<String, SQLiteDatabase>()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        executor.execute {
            try {
                when (call.method) {
                    "open" -> {
                        val dbName = call.argument<String>("name")
                            ?: throw IllegalArgumentException("Missing database name")
                        val dbFile = context.getDatabasePath(dbName)
                        dbFile.parentFile?.mkdirs()
                        val db = openDatabases[dbName]?.takeIf { it.isOpen }
                            ?: SQLiteDatabase.openOrCreateDatabase(dbFile, null).also {
                                it.enableWriteAheadLogging()
                                it.execSQL("PRAGMA foreign_keys = ON;")
                                openDatabases[dbName] = it
                            }
                        postSuccess(result, mapOf(
                            "path" to dbFile.absolutePath,
                            "version" to db.version
                        ))
                    }

                    "getVersion" -> {
                        val db = requireDb(call)
                        postSuccess(result, db.version)
                    }

                    "setVersion" -> {
                        val db = requireDb(call)
                        val version = call.argument<Int>("version")
                            ?: throw IllegalArgumentException("Missing version")
                        db.version = version
                        postSuccess(result, null)
                    }

                    "execute" -> {
                        val db = requireDb(call)
                        val sql = call.argument<String>("sql")
                            ?: throw IllegalArgumentException("Missing sql")
                        val args = call.argument<List<Any?>>("args") ?: emptyList()
                        execWithArgs(db, sql, args)
                        postSuccess(result, null)
                    }

                    "query" -> {
                        val db = requireDb(call)
                        val sql = call.argument<String>("sql")
                            ?: throw IllegalArgumentException("Missing sql")
                        val args = call.argument<List<Any?>>("args") ?: emptyList()
                        val stringArgs = args.map { it?.toString() }.toTypedArray()
                        val rows = ArrayList<Map<String, Any?>>()
                        db.rawQuery(sql, stringArgs).use { cursor ->
                            val colCount = cursor.columnCount
                            val colNames = Array(colCount) { cursor.getColumnName(it) }
                            while (cursor.moveToNext()) {
                                val row = HashMap<String, Any?>(colCount)
                                for (i in 0 until colCount) {
                                    row[colNames[i]] = when (cursor.getType(i)) {
                                        Cursor.FIELD_TYPE_NULL -> null
                                        Cursor.FIELD_TYPE_INTEGER -> cursor.getLong(i)
                                        Cursor.FIELD_TYPE_FLOAT -> cursor.getDouble(i)
                                        Cursor.FIELD_TYPE_STRING -> cursor.getString(i)
                                        Cursor.FIELD_TYPE_BLOB -> cursor.getBlob(i)
                                        else -> cursor.getString(i)
                                    }
                                }
                                rows.add(row)
                            }
                        }
                        postSuccess(result, rows)
                    }

                    "update" -> {
                        val db = requireDb(call)
                        val sql = call.argument<String>("sql")
                            ?: throw IllegalArgumentException("Missing sql")
                        val args = call.argument<List<Any?>>("args") ?: emptyList()
                        val stmt = db.compileStatement(sql)
                        try {
                            bindArgs(stmt, args)
                            val affected = stmt.executeUpdateDelete()
                            postSuccess(result, affected)
                        } finally {
                            stmt.close()
                        }
                    }

                    "batch" -> {
                        val db = requireDb(call)
                        @Suppress("UNCHECKED_CAST")
                        val operations = call.argument<List<Map<String, Any?>>>("operations")
                            ?: emptyList()
                        db.beginTransaction()
                        try {
                            for (op in operations) {
                                val sql = op["sql"] as? String
                                    ?: throw IllegalArgumentException("Batch operation missing sql")
                                @Suppress("UNCHECKED_CAST")
                                val args = op["args"] as? List<Any?> ?: emptyList()
                                execWithArgs(db, sql, args)
                            }
                            db.setTransactionSuccessful()
                            postSuccess(result, operations.size)
                        } finally {
                            db.endTransaction()
                        }
                    }

                    "close" -> {
                        val dbName = call.argument<String>("name")
                            ?: throw IllegalArgumentException("Missing database name")
                        openDatabases.remove(dbName)?.close()
                        postSuccess(result, null)
                    }

                    "deleteDb" -> {
                        val dbName = call.argument<String>("name")
                            ?: throw IllegalArgumentException("Missing database name")
                        openDatabases.remove(dbName)?.close()
                        val dbFile = context.getDatabasePath(dbName)
                        val deleted = SQLiteDatabase.deleteDatabase(dbFile)
                        postSuccess(result, deleted)
                    }

                    else -> mainHandler.post { result.notImplemented() }
                }
            } catch (e: Exception) {
                postError(result, "SQLITE_ERROR", e.message ?: e.toString())
            }
        }
    }

    private fun requireDb(call: MethodCall): SQLiteDatabase {
        val dbName = call.argument<String>("name")
            ?: throw IllegalArgumentException("Missing database name")
        return openDatabases[dbName]?.takeIf { it.isOpen }
            ?: throw IllegalStateException("Database '$dbName' is not open")
    }

    private fun execWithArgs(db: SQLiteDatabase, sql: String, args: List<Any?>) {
        if (args.isEmpty()) {
            db.execSQL(sql)
            return
        }
        val stmt = db.compileStatement(sql)
        try {
            bindArgs(stmt, args)
            stmt.execute()
        } finally {
            stmt.close()
        }
    }

    private fun bindArgs(stmt: SQLiteStatement, args: List<Any?>) {
        for (i in args.indices) {
            val idx = i + 1
            when (val value = args[i]) {
                null -> stmt.bindNull(idx)
                is Int -> stmt.bindLong(idx, value.toLong())
                is Long -> stmt.bindLong(idx, value)
                is Double -> stmt.bindDouble(idx, value)
                is Float -> stmt.bindDouble(idx, value.toDouble())
                is Boolean -> stmt.bindLong(idx, if (value) 1L else 0L)
                is ByteArray -> stmt.bindBlob(idx, value)
                else -> stmt.bindString(idx, value.toString())
            }
        }
    }

    private fun postSuccess(result: MethodChannel.Result, value: Any?) {
        mainHandler.post { result.success(value) }
    }

    private fun postError(result: MethodChannel.Result, code: String, message: String) {
        mainHandler.post { result.error(code, message, null) }
    }

    fun dispose() {
        executor.execute {
            openDatabases.values.forEach { if (it.isOpen) it.close() }
            openDatabases.clear()
        }
        executor.shutdown()
    }
}
