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
    private var gameMode = "single"
    private var round = 0
    private var aliveNpcs = 29
    private var practiceStep = 0
    private var safeTile = 0
    private var finalAlive = true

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
        setup("HLAVNÍ LOBBY", "Vyber si režim a vydej se do arény.")
        val profile = card()
        profile.addView(label("👤  $playerName", 20f, Color.WHITE, true))
        profile.addView(label("Nový hráč  •  Úroveň 1  •  0 XP", 13f, Color.rgb(204, 184, 230)))
        profile.addView(action("UPRAVIT PROFIL") { showProfile() })
        addCard(profile)

        val modes = listOf(
            Triple("🏆  SINGLEPLAYER", "30 účastníků – ty a 29 NPC.", "single"),
            Triple("🌐  MULTIPLAYER", "Aréna pro 30 hráčů. Zatím zkušební lobby s NPC.", "multi"),
            Triple("🎯  TRÉNINK", "Zkoušej překážky a mizející plošiny bez soupeřů.", "training")
        )
        modes.forEach { (name, description, mode) ->
            val item = card()
            item.addView(label(name, 19f, Color.WHITE, true))
            item.addView(label(description, 13f, Color.rgb(201, 185, 222)))
            item.addView(action(if (mode == "multi") "VSTOUPIT DO LOBBY" else "HRÁT  →") {
                if (mode == "training") startTraining() else startTournament(mode)
            })
            addCard(item)
        }

        content.addView(label("🎮  DALŠÍ TESTY", 19f, Color.WHITE, true).apply { setPadding(2, 8, 0, 12) })
        val tests = listOf(
            "✨ Aura Test" to "Zjisti svoji dnešní auru.",
            "⚡ Reflex Test" to "Otestuj rychlost reakcí.",
            "🍀 Luck Test" to "Vyzkoušej svoje štěstí.",
            "🧠 Memory Test" to "Procvič svoji paměť.",
            "🔥 Aura Duel" to "Porovnej svoji auru s rivalem.",
            "🏃 Mini Parkour" to "Připrav se na překážkovou výzvu."
        )
        tests.forEach { (name, description) ->
            val item = card()
            item.addView(label(name, 18f, Color.WHITE, true))
            item.addView(label(description, 13f, Color.rgb(201, 185, 222)))
            item.addView(action("HRÁT  →") { showTest(name) })
            addCard(item)
        }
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

    private fun startTournament(mode: String) {
        gameMode = mode
        round = 0
        aliveNpcs = 29
        finalAlive = true
        showTournamentIntro()
    }
    private fun showTournamentIntro() {
        val heading = if (gameMode == "multi") "MULTIPLAYER LOBBY" else "SINGLEPLAYER"
        val description = if (gameMode == "multi")
            "Zkušební lobby: 1 hráč + 29 NPC. Skutečné online připojení zatím není zapojené."
        else "Čeká tě 29 NPC. Celkem tedy 30 účastníků."
        setup(heading, description)
        val box = card()
        box.addView(label("👥  30 / 30 ÚČASTNÍKŮ", 22f, Color.WHITE, true))
        box.addView(label("Ty: $playerName\nSoupeři: 29 NPC\n\nKola:\n1. Překážková dráha – z 30 na 20\n2. Skákací aréna – z 20 na 10\n3. Finálová kvalifikace – z 10 na 5\n4. Mizející plošiny – poslední hráč vyhrává", 15f, Color.rgb(211, 195, 234)))
        addCard(box)
        content.addView(action("START ZÁVODU") { showRound() })
        content.addView(action("← ZPĚT") { showHome() })
    }
    private fun showRound() {
        if (round >= 3) {
            startFinalPlatforms()
            return
        }
        val targets = listOf(20, 10, 5)
        val names = listOf("PŘEKÁŽKOVÁ DRÁHA", "SKÁKACÍ ARÉNA", "FINÁLOVÁ KVALIFIKACE")
        val target = targets[round]
        setup("KOLO ${round + 1}: ${names[round]}", "Dostaň se do dalšího kola!")
        val box = card()
        box.addView(label("👥  ${aliveNpcs + 1} HRÁČŮ ZBÝVÁ", 21f, Color.WHITE, true))
        box.addView(label("Cíl: dostat se mezi $target nejlepších.\n\nVyber, jak překonáš překážku:", 15f, Color.rgb(211, 195, 234)))
        val result = label("Připrav se!", 20f, Color.rgb(211, 170, 255), true).apply {
            gravity = Gravity.CENTER; setPadding(0, 18, 0, 18)
        }
        box.addView(result)
        box.addView(action("⚡  RYCHLÝ SKOK") {
            val success = Random.nextInt(100) < 82
            if (!success) {
                showEliminated()
            } else {
                aliveNpcs = target - 1
                round++
                result.text = "Povedlo se! Jsi mezi $target nejlepšími."
                box.addView(action("POKRAČOVAT  →") { showRound() })
            }
        })
        addCard(box)
        content.addView(action("← ODEJÍT DO LOBBY") { showHome() })
    }
    private fun showEliminated() {
        setup("KONEC HRY", "Tentokrát to nevyšlo. Zkus to znovu!")
        val box = card()
        box.addView(label("Vyřazení z turnaje", 22f, Color.WHITE, true))
        box.addView(label("Nevadí! Každý pokus tě posune dál.", 15f, Color.rgb(211, 195, 234)))
        addCard(box)
        content.addView(action("HRÁT ZNOVU") { startTournament(gameMode) })
        content.addView(action("ZPĚT DO LOBBY") { showHome() })
    }
    private fun startFinalPlatforms() {
        safeTile = Random.nextInt(9)
        finalAlive = true
        showFinalPlatforms()
    }
    private fun showFinalPlatforms() {
        setup("FINÁLE: MIZEJÍCÍ PLOŠINY", "Posledních 5 hráčů. Stoupni na bezpečnou plošinu!")
        val box = card()
        box.addView(label("🏁  FINÁLE – 5 HRÁČŮ", 21f, Color.WHITE, true))
        box.addView(label("Vyber jednu z devíti plošin. Po každém kroku se plošina propadne. Najdi bezpečnou cestu a vydrž déle než NPC.", 14f, Color.rgb(211, 195, 234)))
        addCard(box)
        val grid = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        for (row in 0..2) {
            val line = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (col in 0..2) {
                val index = row * 3 + col
                val tile = action("⬜") {
                    if (index == safeTile) {
                        aliveNpcs = (aliveNpcs - Random.nextInt(1, 3)).coerceAtLeast(0)
                        if (aliveNpcs == 0) {
                            showWinner()
                        } else {
                            safeTile = Random.nextInt(9)
                            showFinalPlatforms()
                        }
                    } else {
                        showEliminated()
                    }
                }
                line.addView(tile, LinearLayout.LayoutParams(0, 72, 1f).apply { setMargins(4, 4, 4, 4) })
            }
            grid.addView(line)
        }
        addCard(grid)
        content.addView(label("NPC ve finále: $aliveNpcs  •  Ty: stále ve hře", 14f, Color.rgb(211, 195, 234)))
        content.addView(action("← ODEJÍT DO LOBBY") { showHome() })
    }
    private fun showWinner() {
        setup("VÍTĚZSTVÍ! 🏆", "Dokázal jsi to!")
        val box = card()
        box.addView(label("Jsi poslední hráč v aréně!", 23f, Color.WHITE, true))
        box.addView(label("Vyhrál jsi turnaj DOWN TEST ONLINE.", 15f, Color.rgb(211, 195, 234)))
        addCard(box)
        content.addView(action("HRÁT ZNOVU") { startTournament(gameMode) })
        content.addView(action("ZPĚT DO LOBBY") { showHome() })
    }

    private fun startTraining() {
        practiceStep = 0
        safeTile = Random.nextInt(9)
        showTraining()
    }
    private fun showTraining() {
        setup("TRÉNINKOVÁ ZÓNA", "Bez soupeřů. Nauč se přežít mizející plošiny.")
        val box = card()
        box.addView(label("🧪  TRÉNINK – KROK ${practiceStep + 1}", 20f, Color.WHITE, true))
        box.addView(label("Vyzkoušej plošiny. Jedna je bezpečná, ostatní se propadnou. Tady můžeš trénovat, aniž by tě někdo vyřadil z turnaje.", 14f, Color.rgb(211, 195, 234)))
        addCard(box)
        val grid = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL }
        for (row in 0..2) {
            val line = LinearLayout(this).apply { orientation = LinearLayout.HORIZONTAL }
            for (col in 0..2) {
                val index = row * 3 + col
                val tile = action("⬜") {
                    if (index == safeTile) {
                        practiceStep++
                        safeTile = Random.nextInt(9)
                        showTraining()
                    } else {
                        practiceStep = 0
                        safeTile = Random.nextInt(9)
                        setup("PLOŠINA ZMIZELA!", "Tohle byla falešná plošina. Trénink začíná znovu.")
                        content.addView(action("ZKUSIT ZNOVU") { startTraining() })
                        content.addView(action("ZPĚT DO LOBBY") { showHome() })
                    }
                }
                line.addView(tile, LinearLayout.LayoutParams(0, 72, 1f).apply { setMargins(4, 4, 4, 4) })
            }
            grid.addView(line)
        }
        addCard(grid)
        content.addView(label("Úspěšné kroky: $practiceStep", 14f, Color.rgb(211, 195, 234)))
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
