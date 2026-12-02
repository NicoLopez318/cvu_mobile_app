package com.example.cvu_mobile_app

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.UUID

/** Local prototype bridge. No media or credentials are sent to a server. */
class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var cameraFile: File? = null
    private var cameraUri: Uri? = null
    private val maximumBytes = 10L * 1024 * 1024

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cvu/device")
            .setMethodCallHandler { call, result ->
                if (call.method != "capturePhoto" && call.method != "pickDocument") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                if (pending != null) {
                    result.error("BUSY", "Finish the current camera or file selection first.", null)
                    return@setMethodCallHandler
                }
                pending = result
                try {
                    if (call.method == "capturePhoto") capturePhoto() else pickDocument()
                } catch (error: Exception) {
                    cameraFile?.delete()
                    cameraFile = null
                    pending?.error("UNAVAILABLE", "Unable to open camera or files: ${error.localizedMessage}", null)
                    pending = null
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun capturePhoto() {
        val directory = File(cacheDir, "attendance").apply { mkdirs() }
        val file = File(directory, "attendance_${UUID.randomUUID()}.jpg")
        val uri = FileProvider.getUriForFile(this, "$packageName.proof", file)
        cameraFile = file
        cameraUri = uri
        val intent = Intent(MediaStore.ACTION_IMAGE_CAPTURE).apply {
            putExtra(MediaStore.EXTRA_OUTPUT, uri)
            clipData = ClipData.newRawUri("Attendance proof", uri)
            addFlags(Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        // Launches a live camera capture; there is no gallery selection for attendance.
        startActivityForResult(intent, 901)
    }

    @Suppress("DEPRECATION")
    private fun pickDocument() {
        val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "*/*"
            putExtra(Intent.EXTRA_MIME_TYPES, arrayOf("application/pdf", "image/jpeg", "image/png"))
        }
        startActivityForResult(intent, 902)
    }

    @Deprecated("Used for camera and document picker results")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != 901 && requestCode != 902) return
        val result = pending ?: return
        val sourcePhoto = cameraFile
        val sourceUri = if (requestCode == 901) cameraUri else data?.data
        if (resultCode != Activity.RESULT_OK || sourceUri == null) {
            sourcePhoto?.delete()
            cameraFile = null
            cameraUri = null
            pending = null
            result.success(null)
            return
        }
        Thread {
            var copied: File? = null
            try {
                var displayName = sourcePhoto?.name ?: "document"
                if (requestCode == 902) {
                    contentResolver.query(sourceUri, arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE), null, null, null)?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val nameIndex = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                            if (nameIndex >= 0) displayName = cursor.getString(nameIndex) ?: "document"
                            val sizeIndex = cursor.getColumnIndex(OpenableColumns.SIZE)
                            if (sizeIndex >= 0 && !cursor.isNull(sizeIndex) && cursor.getLong(sizeIndex) > maximumBytes) {
                                throw IllegalArgumentException("Each file must be 10 MB or smaller.")
                            }
                        }
                    }
                }
                val directory = File(filesDir, "attachments").apply { mkdirs() }
                val destination = File(directory, UUID.randomUUID().toString())
                copied = destination
                contentResolver.openInputStream(sourceUri)?.use { input ->
                    destination.outputStream().use { output ->
                        val buffer = ByteArray(8192)
                        var total = 0L
                        while (true) {
                            val count = input.read(buffer)
                            if (count == -1) break
                            total += count
                            if (total > maximumBytes) throw IllegalArgumentException("Each file must be 10 MB or smaller.")
                            output.write(buffer, 0, count)
                        }
                        if (total == 0L) throw IllegalArgumentException("The selected file is empty.")
                    }
                } ?: throw IllegalArgumentException("Cannot read this file. Try downloading it first.")
                val signature = ByteArray(8)
                val length = destination.inputStream().use { it.read(signature) }
                val extension = when {
                    length >= 5 && String(signature, 0, 5, Charsets.US_ASCII) == "%PDF-" -> "pdf"
                    length >= 8 && signature.contentEquals(byteArrayOf(0x89.toByte(), 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a)) -> "png"
                    length >= 3 && signature[0] == 0xff.toByte() && signature[1] == 0xd8.toByte() && signature[2] == 0xff.toByte() -> "jpg"
                    else -> throw IllegalArgumentException("Choose a valid PDF, JPG, or PNG file.")
                }
                if (requestCode == 901 && extension == "pdf") throw IllegalArgumentException("The camera did not return a photo. Try again.")
                val safeName = File(displayName).name.substringBeforeLast('.').take(100).ifBlank { "document" } + ".$extension"
                val saved = File(directory, "${destination.name}.$extension")
                check(destination.renameTo(saved)) { "Unable to save this attachment. Try again." }
                copied = saved
                runOnUiThread {
                    result.success(mapOf("name" to safeName, "path" to saved.absolutePath))
                    pending = null
                }
            } catch (error: Exception) {
                copied?.delete()
                runOnUiThread {
                    result.error("FILE_ERROR", error.localizedMessage ?: "Unable to read this file.", null)
                    pending = null
                }
            } finally {
                if (requestCode == 901) {
                    sourcePhoto?.delete()
                    revokeUriPermission(sourceUri, Intent.FLAG_GRANT_WRITE_URI_PERMISSION or Intent.FLAG_GRANT_READ_URI_PERMISSION)
                    cameraFile = null
                    cameraUri = null
                }
            }
        }.start()
    }
}

