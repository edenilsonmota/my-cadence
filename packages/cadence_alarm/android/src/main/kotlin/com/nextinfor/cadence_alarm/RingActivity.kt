package com.nextinfor.cadence_alarm

import android.app.Activity
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.os.Bundle
import android.text.TextUtils
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextClock
import android.widget.TextView

/** Tela do alarme, por cima do bloqueio: a hora, a tarefa e o que fazer. */
class RingActivity : Activity() {
    private val refresh: () -> Unit = { show() }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O_MR1) {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                    WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON,
            )
        }
        RingService.onChange = refresh
        show()
    }

    override fun onDestroy() {
        if (RingService.onChange === refresh) RingService.onChange = null
        super.onDestroy()
    }

    private fun show() {
        val alarm = RingService.ringing
        if (alarm == null) {
            finishAndRemoveTask()
            return
        }
        setContentView(content(alarm))
    }

    private fun content(alarm: Alarm): View {
        val texts = RingTexts(alarm.lang)
        val column = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            gravity = Gravity.CENTER_HORIZONTAL
            setPadding(dp(24), dp(32), dp(24), dp(32))
        }
        fun add(view: View, top: Int) = column.addView(
            view,
            LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT,
                LinearLayout.LayoutParams.WRAP_CONTENT,
            ).apply { topMargin = dp(top) },
        )
        // Espaço que sobra, em cima e no meio.
        fun flex() = column.addView(View(this), LinearLayout.LayoutParams(1, 0, 1f))
        flex()
        add(
            TextClock(this).apply {
                textSize = 72f
                setTextColor(TEXT)
                gravity = Gravity.CENTER
                format12Hour = "h:mm"
                format24Hour = "HH:mm"
            },
            0,
        )
        add(label(alarm.title, 28f, TEXT, lines = 3), 24)
        add(label(alarm.body, 16f, MUTED, lines = 2), 8)
        flex()
        add(button(texts.snooze, ACCENT, ON_ACCENT, 72, RingService.ACTION_SNOOZE), 24)
        val row = LinearLayout(this)
        fun half(view: View, start: Int) = row.addView(
            view,
            LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1f)
                .apply { marginStart = dp(start) },
        )
        half(
            button(
                texts.snoozeLong,
                SURFACE,
                TEXT,
                56,
                RingService.ACTION_SNOOZE,
                SNOOZE_LONG_MINUTES,
            ),
            0,
        )
        half(button(texts.stop, SURFACE, TEXT, 56, RingService.ACTION_STOP), 12)
        add(row, 12)
        add(button(texts.complete, SURFACE, TEXT, 56, RingService.ACTION_COMPLETE), 12)
        return ScrollView(this).apply {
            setBackgroundColor(BACKGROUND)
            isFillViewport = true
            fitsSystemWindows = true
            addView(column)
        }
    }

    private fun label(value: String, size: Float, color: Int, lines: Int) =
        TextView(this).apply {
            text = value
            textSize = size
            setTextColor(color)
            gravity = Gravity.CENTER
            maxLines = lines
            ellipsize = TextUtils.TruncateAt.END
        }

    private fun button(
        label: String,
        background: Int,
        foreground: Int,
        height: Int,
        action: String,
        minutes: Int = SNOOZE_MINUTES,
    ) = TextView(this).apply {
        text = label
        textSize = 18f
        setTextColor(foreground)
        gravity = Gravity.CENTER
        minHeight = dp(height)
        setPadding(dp(12), dp(8), dp(12), dp(8))
        isClickable = true
        isFocusable = true
        this.background = RippleDrawable(
            ColorStateList.valueOf(Color.argb(60, 255, 255, 255)),
            GradientDrawable().apply {
                setColor(background)
                cornerRadius = dp(16).toFloat()
            },
            null,
        )
        setOnClickListener {
            startService(
                RingService.intent(this@RingActivity, action)
                    .putExtra(RingService.EXTRA_MINUTES, minutes),
            )
        }
    }

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    private companion object {
        val BACKGROUND = Color.parseColor("#121212")
        val SURFACE = Color.parseColor("#2A2A2A")
        val TEXT = Color.parseColor("#F5F5F5")
        val MUTED = Color.parseColor("#B0B0B0")
        val ACCENT = Color.parseColor("#5BDBB9")
        val ON_ACCENT = Color.parseColor("#00382B")
    }
}
