package app.kronoblok.kronoblok

import android.content.ContentResolver
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.ImageDecoder
import android.graphics.Matrix
import android.media.ExifInterface
import android.net.Uri
import android.os.Build
import java.io.ByteArrayOutputStream

/** Makes a chosen picture a sensible size for a card: upright, at most [LARGEST] pixels long, saved as JPEG. */
object Pictures {
    private const val LARGEST = 1600

    fun load(resolver: ContentResolver, uri: Uri): ByteArray {
        val picture = if (Build.VERSION.SDK_INT >= 28) {
            ImageDecoder.decodeBitmap(ImageDecoder.createSource(resolver, uri)) { decoder, info, _ ->
                decoder.allocator = ImageDecoder.ALLOCATOR_SOFTWARE
                val scale = LARGEST / maxOf(info.size.width, info.size.height).toFloat()
                if (scale < 1) decoder.setTargetSize(maxOf(1, (info.size.width * scale).toInt()),
                    maxOf(1, (info.size.height * scale).toInt()))
            }
        } else older(resolver, uri)
        // JPEG has no transparency; without this, clear parts would come out black.
        val flat = Bitmap.createBitmap(picture.width, picture.height, Bitmap.Config.ARGB_8888)
        Canvas(flat).apply { drawColor(Color.WHITE); drawBitmap(picture, 0f, 0f, null) }
        return ByteArrayOutputStream().also { flat.compress(Bitmap.CompressFormat.JPEG, 88, it) }.toByteArray()
    }

    /** For Android 8 and earlier, which have no ImageDecoder. */
    internal fun older(resolver: ContentResolver, uri: Uri): Bitmap {
        fun <T> open(use: (java.io.InputStream) -> T): T = requireNotNull(resolver.openInputStream(uri)).use(use)
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        open { BitmapFactory.decodeStream(it, null, bounds) }
        var sample = 1
        while (maxOf(bounds.outWidth, bounds.outHeight) / sample > LARGEST * 2) sample *= 2
        val source = requireNotNull(open {
            BitmapFactory.decodeStream(it, null, BitmapFactory.Options().apply { inSampleSize = sample })
        })
        val matrix = Matrix()
        val scale = minOf(1f, LARGEST / maxOf(source.width, source.height).toFloat())
        matrix.postScale(scale, scale)
        when (open { ExifInterface(it) }.getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_FLIP_HORIZONTAL -> matrix.postScale(-1f, 1f)
            ExifInterface.ORIENTATION_ROTATE_180 -> matrix.postRotate(180f)
            ExifInterface.ORIENTATION_FLIP_VERTICAL -> matrix.postScale(1f, -1f)
            ExifInterface.ORIENTATION_TRANSPOSE -> { matrix.postRotate(90f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_90 -> matrix.postRotate(90f)
            ExifInterface.ORIENTATION_TRANSVERSE -> { matrix.postRotate(270f); matrix.postScale(-1f, 1f) }
            ExifInterface.ORIENTATION_ROTATE_270 -> matrix.postRotate(270f)
        }
        return Bitmap.createBitmap(source, 0, 0, source.width, source.height, matrix, true)
    }
}
