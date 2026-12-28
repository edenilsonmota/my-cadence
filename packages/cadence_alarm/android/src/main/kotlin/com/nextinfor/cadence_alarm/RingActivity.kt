package com.nextinfor.cadence_alarm

import android.app.Activity
import android.content.res.ColorStateList
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.graphics.drawable.RippleDrawable
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.text.TextUtils
import android.text.format.DateFormat
import android.view.Gravity
import android.view.View
import android.view.WindowManager
import android.widget.ImageView
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextClock
import android.widget.TextView
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Tela do alarme, por cima do bloqueio: a tarefa, a soneca e o que fazer. */
class RingActivity : Activity() {
    private var listener: (() -> Unit)? = null
    private val look by lazy { RingLook(this) }
    private val handler = Handler(Looper.getMainLooper())

    /** Soneca escolhida; cada alarme começa de novo em [SNOOZE_MINUTES]. */
    private var minutes = SNOOZE_MINUTES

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
        minutes = savedInstanceState?.getInt(STATE_MINUTES) ?: SNOOZE_MINUTES
        RingService.onChange = {
            minutes = SNOOZE_MINUTES
            show()
        }.also { listener = it }
        show()
    }

    override fun onDestroy() {
        if (RingService.onChange === listener) RingService.onChange = null
        handler.removeCallbacksAndMessages(null)
        super.onDestroy()
    }

    override fun onSaveInstanceState(outState: Bundle) {
        super.onSaveInstanceState(outState)
        outState.putInt(STATE_MINUTES, minutes)
    }

    private fun show() {
        handler.removeCallbacksAndMessages(null)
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
            setPadding(dp(24), dp(40), dp(24), dp(28))
        }
        fun add(view: View, top: Int, width: Int = MATCH, height: Int = WRAP) = column.addView(
            view,
            LinearLayout.LayoutParams(width, height).apply { topMargin = dp(top) },
        )
        // Espaço que sobra, em cima e embaixo do círculo.
        fun flex() = column.addView(View(this), LinearLayout.LayoutParams(1, 0, 1f))

        add(label(alarm.title, 22f, RingLook.TEXT, look.medium, lines = 3), 0)
        add(
            TextClock(this).apply {
                style(15f, RingLook.MUTED, look.regular)
                format12Hour = "'${texts.now}, 'h:mm a"
                format24Hour = "'${texts.now}, 'HH:mm"
            },
            6,
        )
        // Na hora do prazo, o prazo só repetiria a linha de cima.
        val time = SimpleDateFormat("HH:mm", Locale.ROOT).format(Date(alarm.time))
        if (time !in alarm.body) {
            add(label(alarm.body, 15f, RingLook.MUTED, look.regular, lines = 2), 2)
        }

        flex()
        val dial = SnoozeDial(this, look, texts.snoozeWord, texts.minutes)
        dial.setOnClickListener { send(RingService.ACTION_SNOOZE) }
        add(dial, 12, dp(272), dp(272))
        flex()

        val until = label("", 20f, RingLook.TEXT, look.medium, lines = 1)
        until.accessibilityLiveRegion = View.ACCESSIBILITY_LIVE_REGION_POLITE
        val less = step(R.drawable.cadence_ic_minus, texts.less)
        val more = step(R.drawable.cadence_ic_plus, texts.more)
        fun update() {
            until.text = DateFormat.getTimeFormat(this)
                .format(Date(System.currentTimeMillis() + minutes * 60_000L))
            for ((button, on) in listOf(
                less to (minutes > SNOOZE_STEP),
                more to (minutes < SNOOZE_MAX),
            )) {
                button.isEnabled = on
                button.setColorFilter(if (on) RingLook.TEXT else RingLook.OFF)
            }
        }
        fun change(by: Int) {
            minutes = (minutes + by).coerceIn(SNOOZE_STEP, SNOOZE_MAX)
            dial.minutes = minutes
            update()
        }
        less.setOnClickListener { change(-SNOOZE_STEP) }
        more.setOnClickListener { change(SNOOZE_STEP) }
        change(0)
        // A hora em que volta a tocar anda junto com o relógio.
        handler.postDelayed(
            object : Runnable {
                override fun run() {
                    update()
                    handler.postDelayed(this, CLOCK_EVERY)
                }
            },
            CLOCK_EVERY,
        )
        val middle = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            addView(label(texts.ringsAt, 13f, RingLook.MUTED, look.regular, lines = 1))
            addView(until)
        }
        add(
            LinearLayout(this).apply {
                gravity = Gravity.CENTER_VERTICAL
                addView(less, LinearLayout.LayoutParams(dp(60), dp(60)))
                addView(middle, LinearLayout.LayoutParams(0, WRAP, 1f))
                addView(more, LinearLayout.LayoutParams(dp(60), dp(60)))
            },
            12,
            width = dp(240),
        )

        val row = LinearLayout(this)
        fun half(text: String, action: String, start: Int) = row.addView(
            button(text, action),
            LinearLayout.LayoutParams(0, WRAP, 1f).apply { marginStart = dp(start) },
        )
        half(texts.stop, RingService.ACTION_STOP, 0)
        half(texts.completeShort, RingService.ACTION_COMPLETE, 12)
        add(row, 36)
        return ScrollView(this).apply {
            setBackgroundColor(RingLook.BACKGROUND)
            isFillViewport = true
            fitsSystemWindows = true
            addView(column)
        }
    }

    private fun send(action: String) {
        startService(
            RingService.intent(this, action).putExtra(RingService.EXTRA_MINUTES, minutes),
        )
    }

    private fun TextView.style(size: Float, color: Int, face: Typeface) {
        textSize = size
        setTextColor(color)
        typeface = face
        gravity = Gravity.CENTER
    }

    private fun label(value: String, size: Float, color: Int, face: Typeface, lines: Int) =
        TextView(this).apply {
            text = value
            style(size, color, face)
            maxLines = lines
            ellipsize = TextUtils.TruncateAt.END
        }

    private fun step(icon: Int, description: String) = ImageView(this).apply {
        setImageResource(icon)
        scaleType = ImageView.ScaleType.CENTER
        contentDescription = description
        background = pill(30)
    }

    private fun button(value: String, action: String) =
        label(value, 17f, RingLook.TEXT, look.medium, lines = 1).apply {
            minHeight = dp(56)
            setPadding(dp(12), dp(8), dp(12), dp(8))
            background = pill(28)
            setOnClickListener { send(action) }
        }

    private fun pill(radius: Int) = RippleDrawable(
        ColorStateList.valueOf(Color.argb(60, 255, 255, 255)),
        GradientDrawable().apply {
            setColor(RingLook.SURFACE)
            cornerRadius = dp(radius).toFloat()
        },
        null,
    )

    private fun dp(value: Int) = (value * resources.displayMetrics.density).toInt()

    private companion object {
        const val STATE_MINUTES = "minutes"
        const val CLOCK_EVERY = 1_000L
        const val MATCH = LinearLayout.LayoutParams.MATCH_PARENT
        const val WRAP = LinearLayout.LayoutParams.WRAP_CONTENT
    }
}
