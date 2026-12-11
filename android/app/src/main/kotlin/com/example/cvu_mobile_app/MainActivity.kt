package com.example.cvu_mobile_app

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Matrix
import android.graphics.Paint
import android.media.ExifInterface
import android.net.Uri
import android.provider.MediaStore
import android.provider.OpenableColumns
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.UUID

class MainActivity : FlutterActivity() {
    private var pending: MethodChannel.Result? = null
    private var cameraFile: File? = null
    private var cameraUri: Uri? = null
    private var stamp: List<String>? = null
    private var manualBytes: ByteArray? = null
    private val maximumBytes = 10L * 1024 * 1024

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cvu/device")
            .setMethodCallHandler { call, result ->
                if (pending != null) {
                    result.error("BUSY", "Finish the current camera or file selection first.", null)
                    return@setMethodCallHandler
                }
                try {
                    when (call.method) {
                        "capturePhoto" -> {
                            val label = call.argument<String>("label")
                            val latitude = call.argument<Double>("latitude")
                            val longitude = call.argument<Double>("longitude")
                            val accuracy = call.argument<Double>("accuracy")
                            stamp = if (label != null && latitude != null && longitude != null && accuracy != null) {
                                listOf(label, String.format(Locale.US, "%.6f, %.6f (±%.0f m)", latitude, longitude, accuracy))
                            } else null
                            pending = result
                            capturePhoto()
                        }
                        "pickDocument" -> {
                            pending = result
                            pickDocument()
                        }
                        "readManual" -> {
                            val bytes = requireNotNull(call.argument<ByteArray>("bytes"))
                            val dir = File(cacheDir, "manual").apply { mkdirs() }
                            val file = File(dir, "UCU-Student-Manual.pdf").apply { writeBytes(bytes) }
                            val uri = FileProvider.getUriForFile(this, "$packageName.proof", file)
                            startActivity(Intent.createChooser(Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, "application/pdf")
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                clipData = ClipData.newRawUri("Student Manual", uri)
                            }, "Read Student Manual"))
                            result.success(true)
                        }
                        "saveManual" -> {
                            manualBytes = requireNotNull(call.argument<ByteArray>("bytes"))
                            pending = result
                            saveManual()
                        }
                        "openLink" -> {
                            val uri = Uri.parse(requireNotNull(call.argument<String>("url")))
                            require(uri.scheme == "https" && !uri.host.isNullOrBlank()) { "An HTTPS download link is required." }
                            startActivity(Intent(Intent.ACTION_VIEW, uri))
                            result.success(null)
                        }
                        else -> result.notImplemented()
                    }
                } catch (error: Exception) {
                    cameraFile?.delete()
                    cameraFile = null
                    manualBytes = null
                    stamp = null
                    pending = null
                    result.error("UNAVAILABLE", "Unable to open camera or files: ${error.localizedMessage}", null)
                }
            }
    }

    @Suppress("DEPRECATION")
    private fun saveManual() {
        startActivityForResult(Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "application/pdf"
            putExtra(Intent.EXTRA_TITLE, "UCU-Student-Manual.pdf")
        }, 903)
    }

    private fun watermark(file: File, lines: List<String>) {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, bounds)
        var sampleSize = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sampleSize > 1800) sampleSize *= 2
        val decoded = BitmapFactory.decodeFile(file.path, BitmapFactory.Options().apply {
            inSampleSize = sampleSize
        }) ?: error("Unable to read the captured photo.")
        val orientation = ExifInterface(file.path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)
        val transform = Matrix().apply {
            when (orientation) {
                ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> setScale(-1f, 1f)
                ExifInterface.ORIENTATION_ROTATE_180 -> setRotate(180f)
                ExifInterface.ORIENTATION_FLIP_VERTICAL -> setScale(1f, -1f)
                ExifInterface.ORIENTATION_TRANSPOSE -> { setRotate(90f); postScale(-1f, 1f) }
                ExifInterface.ORIENTATION_ROTATE_90 -> setRotate(90f)
                ExifInterface.ORIENTATION_TRANSVERSE -> { setRotate(270f); postScale(-1f, 1f) }
                ExifInterface.ORIENTATION_ROTATE_270 -> setRotate(270f)
            }
        }
        val oriented = Bitmap.createBitmap(decoded, 0, 0, decoded.width, decoded.height, transform, true)
        val image = oriented.copy(Bitmap.Config.ARGB_8888, true)
        if (oriented !== decoded) oriented.recycle()
        decoded.recycle()
        try {
            val canvas = Canvas(image)
            val date = SimpleDateFormat("yyyy-MM-dd HH:mm:ss XXX", Locale.US).format(Date())
            val text = listOf(lines[0], date, lines[1])
            val paint = Paint(Paint.ANTI_ALIAS_FLAG).apply { textSize = image.width * .033f }
            val inset = image.width * .025f
            val lineHeight = paint.textSize * 1.3f
            val top = image.height - 2 * inset - lineHeight * text.size
            paint.color = Color.argb(190, 0, 0, 0)
            canvas.drawRect(0f, top, image.width.toFloat(), image.height.toFloat(), paint)
            paint.color = Color.WHITE
            text.forEachIndexed { index, line -> canvas.drawText(line, inset, top + inset + lineHeight * (index + 1), paint) }
            file.outputStream().use { check(image.compress(Bitmap.CompressFormat.JPEG, 87, it)) }
        } finally {
            image.recycle()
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
        if (requestCode == 903) {
            val result = pending ?: return
            val bytes = manualBytes
            val uri = data?.data
            manualBytes = null
            if (resultCode != Activity.RESULT_OK || uri == null || bytes == null) {
                pending = null
                result.success(false)
                return
            }
            Thread {
                val error = runCatching {
                    val stream = contentResolver.openOutputStream(uri, "wt") ?: error("Unable to write this file.")
                    stream.use { it.write(bytes) }
                }.exceptionOrNull()
                runOnUiThread {
                    pending = null
                    if (error == null) result.success(true)
                    else result.error("FILE_ERROR", error.localizedMessage, null)
                }
            }.start()
            return
        }
        if (requestCode != 901 && requestCode != 902) return
        val result = pending ?: return
        val sourcePhoto = cameraFile
        val sourceUri = if (requestCode == 901) cameraUri else data?.data
        val photoStamp = stamp
        stamp = null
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
                if (requestCode == 901 && photoStamp != null) watermark(destination, photoStamp)
                val savedExtension = if (requestCode == 901 && photoStamp != null) "jpg" else extension
                val safeName = File(displayName).name.substringBeforeLast('.').take(100).ifBlank { "document" } + ".$savedExtension"
                val saved = File(directory, "${destination.name}.$savedExtension")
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

