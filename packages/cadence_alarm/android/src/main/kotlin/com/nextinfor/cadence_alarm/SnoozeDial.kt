package com.nextinfor.cadence_alarm

import android.animation.ValueAnimator
import android.content.Context
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Typeface
import android.view.MotionEvent
import android.view.View
import android.view.animation.AccelerateDecelerateInterpolator
import android.widget.Button
import kotlin.math.hypot
import kotlin.math.min

/**
 * O círculo da soneca: ele inteiro é o botão, o anel enche até
 * [SNOOZE_MAX] minutos e o fundo pulsa enquanto toca.
 */
class SnoozeDial(
    context: Context,
    private val look: RingLook,
    private val label: String,
    private val unit: String,
) : View(context) {
    var minutes = SNOOZE_MINUTES
        set(value) {
            field = value
            contentDescription = "$label, $value $unit"
            sweep.cancel()
            sweep.setFloatValues(shown, value.toFloat())
            sweep.start()
        }

    /** Minutos desenhados no anel, a caminho de [minutes]. */
    private var shown = 0f
    private val sweep = ValueAnimator().apply {
        duration = 250
        addUpdateListener {
            shown = it.animatedValue as Float
            invalidate()
        }
    }

    private var pulse = 0f
    private val beat = ValueAnimator.ofFloat(0f, 1f).apply {
        duration = 1200
        repeatCount = ValueAnimator.INFINITE
        repeatMode = ValueAnimator.REVERSE
        interpolator = AccelerateDecelerateInterpolator()
        addUpdateListener {
            pulse = it.animatedValue as Float
            invalidate()
        }
    }

    private val fill = Paint(Paint.ANTI_ALIAS_FLAG)
    private val ring = Paint(Paint.ANTI_ALIAS_FLAG).apply {
        style = Paint.Style.STROKE
        strokeCap = Paint.Cap.ROUND
    }
    private val text = Paint(Paint.ANTI_ALIAS_FLAG).apply { textAlign = Paint.Align.CENTER }

    init {
        isClickable = true
        isFocusable = true
        minutes = SNOOZE_MINUTES
    }

    override fun getAccessibilityClassName(): CharSequence = Button::class.java.name

    override fun onAttachedToWindow() {
        super.onAttachedToWindow()
        beat.start()
    }

    override fun onDetachedFromWindow() {
        beat.cancel()
        sweep.cancel()
        super.onDetachedFromWindow()
    }

    /** Fora do círculo não conta: os cantos ficam perto dos outros botões. */
    override fun onTouchEvent(event: MotionEvent): Boolean {
        val outside = hypot(event.x - width / 2f, event.y - height / 2f) > min(width, height) / 2f
        if (outside && event.actionMasked == MotionEvent.ACTION_DOWN) return false
        return super.onTouchEvent(event)
    }

    override fun drawableStateChanged() {
        super.drawableStateChanged()
        invalidate()
    }

    override fun onDraw(canvas: Canvas) {
        val x = width / 2f
        val y = height / 2f
        // Medidas do desenho: 272 de lado, com o disco de 212 no meio.
        val u = min(width, height) / 272f

        fill.color = look.accent
        fill.alpha = (255 * (0.06f + 0.05f * pulse)).toInt()
        canvas.drawCircle(x, y, (125 + 11 * pulse) * u, fill)
        fill.color = look.mix(if (isPressed) 0.2f else 0.08f)
        canvas.drawCircle(x, y, 106 * u, fill)

        ring.strokeWidth = 8 * u
        ring.color = look.mix(0.18f)
        canvas.drawCircle(x, y, 100 * u, ring)
        ring.color = look.accent
        canvas.drawArc(
            x - 100 * u,
            y - 100 * u,
            x + 100 * u,
            y + 100 * u,
            -90f,
            360f * shown / SNOOZE_MAX,
            false,
            ring,
        )

        fun line(value: String, size: Float, baseline: Float, color: Int, face: Typeface) {
            text.textSize = size * u
            text.color = color
            text.typeface = face
            canvas.drawText(value, x, y + baseline * u, text)
        }
        line(label, 16f, -43f, look.accent, look.medium)
        line("$minutes", 78f, 28f, RingLook.TEXT, look.regular)
        line(unit, 15f, 56f, RingLook.MUTED, look.regular)
    }
}
