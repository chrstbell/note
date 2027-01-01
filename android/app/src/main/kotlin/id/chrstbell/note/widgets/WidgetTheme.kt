package id.chrstbell.note.widgets

import android.content.Context
import id.chrstbell.note.R

/**
 * Colors used by the home-screen widgets.
 *
 * Every value comes from a color resource. `res/values-v31/colors.xml` and
 * `res/values-v34/colors.xml` (plus their `-night` variants) point the whole
 * palette at the phone's Material You system colors, following the system's
 * light / dark style; older releases and `values-night` keep the app's
 * blue/lime fallback palette.
 */
data class WidgetPalette(
    val ink: Int,
    val muted: Int,
    val done: Int,
    val date: Int,
    val accent: Int,
    val onAccent: Int,
    val barTitle: Int,
    val barSubtitle: Int,
) {
    companion object {
        fun from(context: Context): WidgetPalette {
            val ink = context.getColor(R.color.widget_ink)
            return WidgetPalette(
                ink = ink,
                muted = context.getColor(R.color.widget_muted),
                done = context.getColor(R.color.widget_done_text),
                date = (ink and 0x00FFFFFF) or 0xA8000000.toInt(),
                accent = context.getColor(R.color.widget_accent),
                onAccent = context.getColor(R.color.widget_on_accent),
                barTitle = context.getColor(R.color.widget_bar_title),
                barSubtitle = context.getColor(R.color.widget_bar_subtitle),
            )
        }
    }
}
