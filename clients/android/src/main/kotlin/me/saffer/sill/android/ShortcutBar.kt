package me.saffer.sill.android

import android.content.Context
import android.graphics.RectF
import android.graphics.drawable.GradientDrawable
import android.widget.HorizontalScrollView
import android.widget.LinearLayout
import me.saffer.sill.core.ui.KeyRow
import me.saffer.sill.core.ui.Palette
import me.saffer.sill.core.ui.Rect
import me.saffer.sill.core.ui.Ui

internal class ShortcutBar(context: Context, private val dp: Dp, private val onTap: (KeyRow.Key) -> Unit) :
    HorizontalScrollView(context) {

    private val row = LinearLayout(context)
    private var shown = emptyList<KeyRow.Key>()
    private var caps = emptyList<KeyCapView>()

    init {
        isHorizontalScrollBarEnabled = false
        isHorizontalFadingEdgeEnabled = true
        overScrollMode = OVER_SCROLL_IF_CONTENT_SCROLLS
        background = GradientDrawable().apply {
            setColor(Palette.panel.argb)
            cornerRadius = dp(Ui.capRadius * 2)
            setStroke(dp(1.0).toInt(), Palette.control.argb)
        }
        addView(row)
    }

    fun update(keys: List<KeyRow.Key>, latched: Long, keyboard: Boolean, portraitTrackpad: Boolean) {
        if (keys != shown) {
            shown = keys
            row.removeAllViews()
            caps = keys.map { key ->
                val width = dp(capWidth(key)).toInt()
                KeyCapView(context, dp, key).apply {
                    onTap = this@ShortcutBar.onTap
                    drawn = RectF(dp(2.0), dp(4.0), width - dp(2.0), dp(44.0))
                    row.addView(this, LinearLayout.LayoutParams(width, dp(48.0).toInt()))
                }
            }
            scrollTo(0, 0)
        }
        for (cap in caps) {
            cap.lit = when (val key = cap.key) {
                is KeyRow.Key.Modifier -> latched and key.bit != 0L
                KeyRow.Key.Keyboard -> keyboard
                KeyRow.Key.Trackpad -> portraitTrackpad
                else -> false
            }
        }
    }

    companion object {
        fun centred(room: Rect, keys: List<KeyRow.Key>): Rect {
            val width = minOf(room.width, keys.sumOf(::capWidth))
            return Rect(room.midX - width / 2, room.minY, width, ShortcutPlacement.height)
        }

        private fun capWidth(key: KeyRow.Key) = if (key is KeyRow.Key.Editing) 72.0 else 48.0
    }
}
