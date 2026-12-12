package com.zuji.zuji

import android.content.ContentValues
import android.graphics.Bitmap
import android.media.MediaMetadataRetriever
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zuji/video_thumb")
            .setMethodCallHandler { call, result ->
                if (call.method == "thumbnail") {
                    val path = call.argument<String>("path") ?: ""
                    val outDir = call.argument<String>("outDir") ?: ""
                    result.success(generateThumbnail(path, outDir))
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "zuji/export")
            .setMethodCallHandler { call, result ->
                if (call.method == "saveImage") {
                    val path = call.argument<String>("path") ?: ""
                    result.success(saveToGallery(path))
                } else {
                    result.notImplemented()
                }
            }
    }

    private fun generateThumbnail(videoPath: String, outDir: String): String? {
        if (videoPath.isEmpty()) return null
        return try {
            val retriever = MediaMetadataRetriever()
            retriever.setDataSource(videoPath)
            // 取 1 秒处的一帧作为封面
            val bitmap: Bitmap? = retriever.getFrameAtTime(1_000_000, MediaMetadataRetriever.OPTION_CLOSEST_SYNC)
            retriever.release()
            if (bitmap == null) {
                null
            } else {
                val out = File(outDir, "thumb_${System.currentTimeMillis()}.jpg")
                FileOutputStream(out).use { fos ->
                    bitmap.compress(Bitmap.CompressFormat.JPEG, 75, fos)
                }
                bitmap.recycle()
                out.absolutePath
            }
        } catch (e: Exception) {
            null
        }
    }

    private fun saveToGallery(path: String): Boolean {
        if (path.isEmpty()) return false
        return try {
            val file = File(path)
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, "zuji_${System.currentTimeMillis()}.png")
                put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/足迹")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
            }
            val resolver = contentResolver
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)
                ?: return false
            resolver.openOutputStream(uri)?.use { out ->
                FileInputStream(file).use { input -> input.copyTo(out) }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            }
            true
        } catch (e: Exception) {
            false
        }
    }
}
