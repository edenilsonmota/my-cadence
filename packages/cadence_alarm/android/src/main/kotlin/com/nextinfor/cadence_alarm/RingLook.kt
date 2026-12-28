package com.nextinfor.cadence_alarm

import android.content.Context
import android.graphics.Color
import android.graphics.Typeface

/** Aparência da tela do alarme: a cor de destaque escolhida no app e a Inter. */
class RingLook(context: Context) {
    val accent = store(context).getInt(ACCENT, Color.parseColor("#5BDBB9"))
    val regular = font(context, 400, Typeface.SANS_SERIF)
    val medium = font(context, 600, Typeface.create("sans-serif-medium", Typeface.NORMAL))

    /** O fundo com um tanto da cor de destaque. */
    fun mix(amount: Float): Int {
        fun part(of: (Int) -> Int) =
            (of(BACKGROUND) + (of(accent) - of(BACKGROUND)) * amount).toInt()
        return Color.rgb(part(Color::red), part(Color::green), part(Color::blue))
    }

    /** A fonte vem dos arquivos do app; sem ela, a do sistema. */
    private fun font(context: Context, weight: Int, fallback: Typeface): Typeface =
        runCatching {
            Typeface.createFromAsset(
                context.assets,
                "flutter_assets/assets/fonts/inter/Inter-$weight.ttf",
            )
        }.getOrDefault(fallback)

    companion object {
        val BACKGROUND = Color.parseColor("#0E0F0F")
        val SURFACE = Color.parseColor("#1E2020")
        val TEXT = Color.parseColor("#F4F5F5")
        val MUTED = Color.parseColor("#9BA1A0")
        val OFF = Color.parseColor("#565B5B")

        private const val ACCENT = "accent"

        private fun store(context: Context) =
            context.getSharedPreferences("cadence_ring_look", Context.MODE_PRIVATE)

        fun saveAccent(context: Context, color: Int) =
            store(context).edit().putInt(ACCENT, color).apply()
    }
}
