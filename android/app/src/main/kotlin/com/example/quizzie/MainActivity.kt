package com.example.quizzie

import android.Manifest
import android.content.ContentValues
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream

class MainActivity : FlutterActivity() {
    private data class PendingLegacySave(
        val sourcePath: String,
        val fileName: String,
        val result: MethodChannel.Result,
    )

    private var pendingLegacySave: PendingLegacySave? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "quizzie/attachment_storage")
            .setMethodCallHandler { call, result ->
                if (call.method != "saveToDownloads") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }

                val arguments = call.arguments as? Map<*, *>
                val sourcePath = arguments?.get("sourcePath") as? String
                val fileName = arguments?.get("fileName") as? String
                val contentType = arguments?.get("contentType") as? String
                if (sourcePath == null || fileName == null || contentType == null) {
                    result.error("invalid_argument", "A source path, filename, and content type are required.", null)
                    return@setMethodCallHandler
                }

                val source = File(sourcePath)
                if (!source.isFile) {
                    result.error("file_not_found", "The downloaded attachment could not be found.", null)
                    return@setMethodCallHandler
                }

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    saveWithMediaStore(source, fileName, contentType, result)
                } else {
                    requestLegacyStoragePermission(sourcePath, fileName, result)
                }
            }
    }

    private fun saveWithMediaStore(
        source: File,
        fileName: String,
        contentType: String,
        result: MethodChannel.Result,
    ) {
        var destinationUri: android.net.Uri? = null
        try {
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, fileName)
                put(MediaStore.MediaColumns.MIME_TYPE, contentType)
                put(MediaStore.MediaColumns.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            destinationUri = contentResolver.insert(
                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                values,
            ) ?: throw IllegalStateException("Could not create a file in Downloads.")

            val output = contentResolver.openOutputStream(destinationUri)
                ?: throw IllegalStateException("Could not open the Downloads file.")
            FileInputStream(source).use { input -> output.use { input.copyTo(it) } }

            val completed = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            contentResolver.update(destinationUri, completed, null, null)
            result.success("Downloads/$fileName")
        } catch (error: Exception) {
            destinationUri?.let { contentResolver.delete(it, null, null) }
            result.error("save_failed", error.message ?: "Could not save to Downloads.", null)
        }
    }

    private fun requestLegacyStoragePermission(
        sourcePath: String,
        fileName: String,
        result: MethodChannel.Result,
    ) {
        if (pendingLegacySave != null) {
            result.error("save_in_progress", "Another save request is already waiting for permission.", null)
            return
        }
        if (checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) == PackageManager.PERMISSION_GRANTED) {
            saveToLegacyDownloads(sourcePath, fileName, result)
            return
        }
        pendingLegacySave = PendingLegacySave(sourcePath, fileName, result)
        requestPermissions(
            arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE),
            LEGACY_STORAGE_PERMISSION_REQUEST,
        )
    }

    private fun saveToLegacyDownloads(
        sourcePath: String,
        fileName: String,
        result: MethodChannel.Result,
    ) {
        try {
            val downloads = Environment.getExternalStoragePublicDirectory(
                Environment.DIRECTORY_DOWNLOADS,
            )
            if (!downloads.exists() && !downloads.mkdirs()) {
                throw IllegalStateException("Could not create the Downloads folder.")
            }
            val destination = uniqueFile(downloads, fileName)
            File(sourcePath).copyTo(destination)
            result.success(destination.absolutePath)
        } catch (error: Exception) {
            result.error("save_failed", error.message ?: "Could not save to Downloads.", null)
        }
    }

    private fun uniqueFile(directory: File, fileName: String): File {
        val original = File(directory, fileName)
        if (!original.exists()) return original

        val extension = original.extension.let { if (it.isEmpty()) "" else ".$it" }
        val baseName = original.nameWithoutExtension
        var suffix = 1
        var candidate: File
        do {
            candidate = File(directory, "$baseName ($suffix)$extension")
            suffix++
        } while (candidate.exists())
        return candidate
    }

    @Deprecated("Deprecated in Java")
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != LEGACY_STORAGE_PERMISSION_REQUEST) return

        val pending = pendingLegacySave ?: return
        pendingLegacySave = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            saveToLegacyDownloads(pending.sourcePath, pending.fileName, pending.result)
        } else {
            pending.result.error("permission_denied", "Storage permission was denied.", null)
        }
    }

    private companion object {
        const val LEGACY_STORAGE_PERMISSION_REQUEST = 8142
    }
}
