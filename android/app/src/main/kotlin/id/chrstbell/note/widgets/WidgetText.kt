package id.chrstbell.note.widgets

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.os.Build
import android.text.TextPaint
import android.text.TextUtils
import id.chrstbell.note.R
import kotlin.math.ceil

/** The four Plus Jakarta Sans weights bundled in res/font for the widgets. */
enum class WidgetWeight(val fontRes: Int) {
    MEDIUM(R.font.plus_jakarta_sans_medium),
    SEMIBOLD(R.font.plus_jakarta_sans_semibold),
    BOLD(R.font.plus_jakarta_sans_bold),
    EXTRABOLD(R.font.plus_jakarta_sans_extrabold),
}

/**
 * Draws widget text with the app's Plus Jakarta Sans font.
 *
 * Launchers inflate RemoteViews with their own context and ignore
 * `android:fontFamily` font resources in widget layouts, which left widget
 * text in the system Roboto. Rendering the text to a small bitmap with the
 * app's bundled Typefaces and handing it to an ImageView guarantees every
 * launcher shows the exact same typography as the Flutter app.
 */
object WidgetText {
    private const val COLOR_INK = 0xFF141B34.toInt()
    private const val COLOR_LIME = 0xFFC6F16D.toInt()
    private val typefaces = HashMap<Int, Typeface>()

    private fun typeface(context: Context, weight: WidgetWeight): Typeface {
        return typefaces.getOrPut(weight.fontRes) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    context.resources.getFont(weight.fontRes)
                } else {
                    Typeface.create("sans-serif", Typeface.NORMAL)
                }
            } catch (_: Exception) {
                Typeface.DEFAULT
            }
        }
    }

    /**
     * Renders [text] as a single line of text, ellipsized with "…" when it
     * does not fit into [maxWidthPx]. The bitmap is exactly as large as the
     * visible glyphs (never wider than [maxWidthPx]) and carries the display
     * density so an ImageView with wrap_content shows it at its natural size.
     */
    fun bitmap(
        context: Context,
        text: String,
        sizeSp: Float,
        weight: WidgetWeight,
        color: Int,
        maxWidthPx: Int,
        letterSpacing: Float = 0f,
        strikeThrough: Boolean = false,
    ): Bitmap {
        val metrics = context.resources.displayMetrics
        val paint = TextPaint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = typeface(context, weight)
            textSize = sizeSp * metrics.scaledDensity
            this.color = color
            this.letterSpacing = letterSpacing
            if (strikeThrough) {
                flags = flags or Paint.STRIKE_THRU_TEXT_FLAG
            }
        }
        val limit = maxWidthPx.coerceAtLeast(8)
        val shown: CharSequence = TextUtils.ellipsize(
            text,
            paint,
            limit.toFloat(),
            TextUtils.TruncateAt.END,
        )
        val measured = paint.measureText(shown, 0, shown.length)
        val fontMetrics = paint.fontMetrics
        val width = ceil(measured).toInt().coerceIn(1, limit)
        val height = ceil(fontMetrics.descent - fontMetrics.ascent).toInt().coerceAtLeast(1)
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        Canvas(bitmap).drawText(shown, 0, shown.length, 0f, -fontMetrics.ascent, paint)
        bitmap.density = metrics.densityDpi
        return bitmap
    }

    /**
     * Round navy counter with a lime number, placed on the top-right corner
     * of the Today card's white arrow button when completed items exist.
     */
    fun badge(context: Context, text: String, sizeDp: Float = 20f): Bitmap {
        val metrics = context.resources.displayMetrics
        val size = (sizeDp * metrics.density).toInt().coerceAtLeast(8)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val radius = size / 2f
        val background = Paint(Paint.ANTI_ALIAS_FLAG).apply { color = COLOR_INK }
        canvas.drawCircle(radius, radius, radius, background)
        val number = Paint(Paint.ANTI_ALIAS_FLAG or Paint.SUBPIXEL_TEXT_FLAG).apply {
            typeface = typeface(context, WidgetWeight.EXTRABOLD)
            val factor = if (text.length >= 2) 8.5f else 11f
            textSize = factor * metrics.scaledDensity
            color = COLOR_LIME
            textAlign = Paint.Align.CENTER
        }
        val fm = number.fontMetrics
        val baseline = radius - (fm.ascent + fm.descent) / 2f
        canvas.drawText(text, radius, baseline, number)
        bitmap.density = metrics.densityDpi
        return bitmap
    }
}
