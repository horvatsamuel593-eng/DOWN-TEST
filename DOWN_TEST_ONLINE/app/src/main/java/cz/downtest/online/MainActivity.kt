package cz.downtest.online

import android.app.Activity
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.view.Gravity
import android.view.View
import android.widget.Button
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import kotlin.random.Random

class MainActivity : Activity() {
    private val purple = Color.rgb(164, 92, 255)
    private val bg = Color.rgb(13, 9, 24)
    private val panel = Color.rgb(31, 22, 49)
    private lateinit var content: LinearLayout
    private var playerName = "TESTER_01"

    private fun rounded(color: Int, radius: Float = 22f) = GradientDrawable().apply {
        setColor(color); cornerRadius = radius
    }
    private fun label(value: String, size: Float, color: Int = Color.WHITE, bold: Boolean = false) =
        TextView(this).apply {
            text = value; textSize = size; setTextColor(color)
            if (bold) typeface = Typeface.DEFAULT_BOLD
            gravity = Gravity.CENTER_VERTICAL
        }
    private fun action(value: String, run: () -> Unit) = Button(this).apply {
        text = value; isAllCaps = false; textSize = 15f; setTextColor(Color.WHITE)
        background = rounded(purple, 18f); setPadding(18, 10, 18, 10)
        setOnClickListener { run() }
    }
    private fun setup(title: String, subtitle: String) {
        val root = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL; setPadding(18, 18, 18, 22)
            background = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM,
                intArrayOf(Color.rgb(48, 23, 79), bg, Color.BLACK))
        }
        val header = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL }
        header.addView(label("DOWN TEST", 21f, Color.WHITE, true), LinearLayout.LayoutParams(0, -2, 1f))
        header.addView(label("ONLINE", 13f, Color.rgb(207, 171, 255), true))
        root.addView(header)
        root.addView(label(title, 27f, Color.WHITE, true).apply {
            gravity = Gravity.CENTER; setPadding(0, 27, 0, 4)
        })
        root.addView(label(subtitle, 14f, Color.rgb(205, 188, 228)).apply {
            gravity = Gravity.CENTER; setPadding(0, 0, 0, 18)
        })
        val scroll = ScrollView(this)
        content = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        scroll.addView(content)
        root.addView(scroll, LinearLayout.LayoutParams(-1, 0, 1f))
        setContentView(root)
    }
    private fun card() = LinearLayout(this).apply {
        orientation = LinearLayout.VERTICAL; setPadding(16, 15, 16, 15); background = rounded(panel)
    }
    private fun addCard(view: View) {
        val lp = LinearLayout.LayoutParams(-1, -2); lp.bottomMargin = 12; content.addView(view, lp)
    }
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        window.statusBarColor = bg; window.navigationBarColor = bg
        showHome()
    }
    private fun showHome() {
        setup("HLAVNÍ LOBBY", "Všechny testy jsou odemčené. Vyber si, co chceš hrát.")
        val profile = card()
        profile.addView(label("👤  $playerName", 20f, Color.WHITE, true))
        profile.addView(label("Nový hráč  •  Úroveň 1  •  0 XP", 13f, Color.rgb(204, 184, 230)))
        profile.addView(action("UPRAVIT PROFIL") { showProfile() })
        addCard(profile)
        val lobby = card()
        lobby.addView(label("🌌  ONLINE LOBBY", 19f, Color.WHITE, true))
        lobby.addView(label("Vítej ve světě DOWN TEST! Tady budeš potkávat další hráče.", 14f, Color.rgb(210, 197, 230)))
        lobby.addView(label("🟣  Tréninková zóna  •  Multiplayer připravujeme", 12f, Color.rgb(195, 164, 235)))
        addCard(lobby)
        content.addView(label("🎮  VŠECHNY MÓDY", 19f, Color.WHITE, true).apply { setPadding(2, 8, 0, 12) })
        val modes = listOf(
            "✨ Aura Test" to "Zjisti svoji dnešní auru.",
            "⚡ Reflex Test" to "Otestuj rychlost reakcí.",
            "🍀 Luck Test" to "Vyzkoušej svoje štěstí.",
            "🧠 Memory Test" to "Procvič svoji paměť.",
            "🔥 Aura Duel" to "Porovnej svoji auru s rivalem.",
            "🏃 Mini Parkour" to "Připrav se na překážkovou výzvu."
        )
        modes.forEach { (name, description) ->
            val item = card()
            item.addView(label(name, 18f, Color.WHITE, true))
            item.addView(label(description, 13f, Color.rgb(201, 185, 222)))
            item.addView(action("HRÁT  →") { showTest(name) })
            addCard(item)
        }
        content.addView(label("Verze 1.0 • První základ aplikace", 11f, Color.rgb(151, 132, 177)).apply {
            gravity = Gravity.CENTER; setPadding(0, 8, 0, 10)
        })
    }
    private fun showProfile() {
        setup("TVŮJ PROFIL", "Změň si jméno hráče.")
        val box = card()
        box.addView(label("Aktuální jméno: $playerName", 18f, Color.WHITE, true))
        box.addView(action("ZMĚNIT JMÉNO") {
            val input = android.widget.EditText(this).apply {
                setText(playerName); setTextColor(Color.WHITE); hint = "Jméno hráče"; setSingleLine()
            }
            android.app.AlertDialog.Builder(this).setTitle("Jméno hráče").setView(input)
                .setPositiveButton("ULOŽIT") { _, _ ->
                    val value = input.text.toString().trim()
                    if (value.isNotEmpty()) playerName = value.take(16)
                    showHome()
                }.setNegativeButton("ZRUŠIT", null).show()
        })
        addCard(box)
        content.addView(action("← ZPĚT DO LOBBY") { showHome() })
    }
    private fun showTest(name: String) {
        setup(name, "Tento mód je v první verzi odemčený.")
        val box = card()
        box.addView(label("PŘIPRAVEN?", 20f, Color.WHITE, true))
        box.addView(label("Výsledek je zábavný herní test.", 13f, Color.rgb(205, 188, 228)))
        val result = label("Stiskni START a zahraj si.", 22f, Color.rgb(211, 170, 255), true).apply {
            gravity = Gravity.CENTER; setPadding(0, 22, 0, 22)
        }
        box.addView(result)
        box.addView(action("START TESTU") {
            result.text = when {
                name.contains("Aura") -> {
                    val aura = listOf("Fialová", "Modrá", "Růžová", "Zelená", "Zlatá").random()
                    "Tvoje aura: $aura\n${Random.nextInt(50, 101)} %"
                }
                name.contains("Luck") -> "ŠTĚSTÍ: ${Random.nextInt(0, 101)} %"
                name.contains("Reflex") -> "REAKCE: ${Random.nextInt(180, 650)} ms"
                name.contains("Duel") -> if (Random.nextBoolean()) "VYHRÁL JSI! 🏆" else "Rival tentokrát vyhrál!"
                name.contains("Memory") -> "Zapamatuj si:  ↑  →  ↓  ←\nPaměťový trénink dokončen!"
                else -> "🏁 Výzva splněna! Získáváš 10 XP."
            }
        })
        addCard(box)
        content.addView(action("← ZPĚT DO LOBBY") { showHome() })
    }
}
