package id.chrstbell.note.widgets

import android.content.Context
import id.chrstbell.note.R

/**
 * Colors used by the home-screen widgets.
 *
 * Every value comes from a color resource so `res/values-v31/colors.xml` can
 * point the whole palette at the phone's Material You (Android 12+) system
 * colors when the device offers its own style. Older releases keep the app's
 * blue/lime palette from `res/values/colors.xml`.
 */
data class WidgetPalette(
    val ink: Int,
    val muted: Int,
    val done: Int,
    val date: Int,
    val lime: Int,
    val white: Int,
    val subtitle: Int,
    val blue: Int,
    val blueSoft: Int,
    val canvas: Int,
    val border: Int,
    val line: Int,
) {
    companion object {
        fun from(context: Context): WidgetPalette {
            val ink = context.getColor(R.color.widget_ink)
            return WidgetPalette(
                ink = ink,
                muted = context.getColor(R.color.widget_muted),
                done = context.getColor(R.color.widget_done_text),
                date = (ink and 0x00FFFFFF) or 0xA8000000.toInt(),
                lime = context.getColor(R.color.widget_lime),
                white = context.getColor(R.color.widget_white),
                subtitle = context.getColor(R.color.widget_subtitle),
                blue = context.getColor(R.color.widget_blue),
                blueSoft = context.getColor(R.color.widget_blue_soft),
                canvas = context.getColor(R.color.widget_canvas),
                border = context.getColor(R.color.widget_border),
                line = context.getColor(R.color.widget_line),
            )
        }
    }
}
