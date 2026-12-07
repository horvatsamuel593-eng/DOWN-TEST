extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")
const JOYSTICK_SCRIPT := preload("res://scripts/joystick.gd")

var player: CharacterBody3D
var camera: Camera3D
var status_label: Label
var section_panel: PanelContainer
var section_content: VBoxContainer
var coins := 1000
var gems := 0
var downpoints := 0
var free_pass_claimed := false
var course_started := false
var finish_area: Area3D
var currency_label: Label
var xp_label: Label
var xp_bar: ProgressBar
var level := 1
var xp_progress := 0.0
var claimed_pass_rewards: Array = []
var pass_skin_unlocked := false
var current_section := "DOWNY"
var stage_number := 0
var stage_name := ""
var loading_overlay: Control
var loading_progress: ProgressBar
var loading_title: Label
var language_code := "cs"
var nav_button_nodes: Array = []
var play_button_node: Button
var lobby_music: AudioStreamPlayer
var player_name := "Downy hráč"
var wins := 0
var selected_map_index := 0
var daily_claim_date := ""
var master_volume := 0.8
var music_volume := 0.65
var sound_muted := false
var shop_owned: Array = []
var chest_skins: Array = []
var selected_nameplate := "ZÁKLADNÍ"
var selected_emote := "MÁVNUTÍ"
var selected_downy_color := "MODRÁ"
var daily_task_date := ""
var daily_task_claimed: Array = []
var daily_streak := 0
var last_login_date := ""
var trophies := 0
var map_wins: Array = [0, 0, 0, 0]
var map_best_times: Array = [0.0, 0.0, 0.0, 0.0]
var race_started_msec := 0
var last_race_time := 0.0
var achievement_claimed: Array = []
var task_progress: Array = [0, 0, 0]
var secret_shop_claim_date := ""
var map_selection_overlay: Control
var map_selection_label: Label
var map_selection_button: Button
var map_selection_ready := false
var race_controls: Array = []
var lobby_hud_nodes: Array = []

func _ready() -> void:
    _load_progress()
    _update_login_streak()
    _setup_input()
    _make_world()
    _make_lobby()
    _make_player()
    _make_camera()
    _make_hud()
    _make_lobby_music()

func _setup_input() -> void:
    _add_key_action("move_forward", KEY_W)
    _add_key_action("move_forward", KEY_UP)
    _add_key_action("move_back", KEY_S)
    _add_key_action("move_back", KEY_DOWN)
    _add_key_action("move_left", KEY_A)
    _add_key_action("move_left", KEY_LEFT)
    _add_key_action("move_right", KEY_D)
    _add_key_action("move_right", KEY_RIGHT)
    _add_key_action("jump", KEY_SPACE)
    _add_key_action("crouch", KEY_CTRL)

func _add_key_action(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = key
    InputMap.action_add_event(action, event)


func _make_lobby_music() -> void:
    # Original procedurally generated arcade loop; no external copyrighted song.
    var sample_rate := 22050
    var seconds := 8.0
    var sample_count := int(sample_rate * seconds)
    var samples := PackedByteArray()
    samples.resize(sample_count * 2)
    var melody := [523.25, 659.25, 783.99, 659.25, 587.33, 698.46, 880.0, 698.46,
        523.25, 659.25, 783.99, 987.77, 880.0, 783.99, 659.25, 587.33]
    var beat_seconds := 0.5
    for i in range(sample_count):
        var time := float(i) / float(sample_rate)
        var beat_index := int(time / beat_seconds)
        var note_index := beat_index % melody.size()
        var note_time := fposmod(time, beat_seconds)
        var envelope := minf(1.0, note_time * 18.0) * (1.0 - 0.18 * note_time / beat_seconds)
        var lead := sin(TAU * melody[note_index] * time) * 0.20
        var bass_frequency: float = [130.81, 146.83, 164.81, 196.0][(beat_index / 4) % 4]
        var bass := sin(TAU * bass_frequency * time) * 0.16
        var kick := 0.0
        if note_time < 0.12:
            kick = sin(TAU * (70.0 - 35.0 * note_time / 0.12) * time) * (1.0 - note_time / 0.12) * 0.22
        var value := clampf((lead + bass + kick) * envelope, -0.95, 0.95)
        samples.encode_s16(i * 2, int(value * 32767.0))
    var music_stream := AudioStreamWAV.new()
    music_stream.format = AudioStreamWAV.FORMAT_16_BITS
    music_stream.mix_rate = sample_rate
    music_stream.stereo = false
    music_stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
    music_stream.loop_begin = 0
    music_stream.loop_end = sample_count
    music_stream.data = samples
    lobby_music = AudioStreamPlayer.new()
    lobby_music.name = "OriginalLobbyMusic"
    lobby_music.stream = music_stream
    lobby_music.volume_db = -12.0 + linear_to_db(maxf(music_volume, 0.001))
    add_child(lobby_music)
    _apply_audio_settings()
    lobby_music.play()

func _make_world() -> void:
    var env := WorldEnvironment.new()
    var environment := Environment.new()
    environment.background_mode = Environment.BG_SKY
    environment.sky = Sky.new()
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.65, 0.68, 0.82)
    environment.ambient_light_energy = 0.8
    env.environment = environment
    add_child(env)
    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-48, -32, 0)
    sun.light_energy = 1.2
    add_child(sun)

func _make_lobby() -> void:
    _box("Lobby floor", Vector3(0, -0.5, 0), Vector3(30, 1, 30), Color(0.28, 0.20, 0.48))
    _box("Front stage", Vector3(0, 0.05, -8), Vector3(12, 0.3, 3), Color(0.55, 0.28, 0.88))
    _box("Left decoration", Vector3(-10, 1.5, -5), Vector3(1, 3, 1), Color(0.95, 0.45, 0.72))
    _box("Right decoration", Vector3(10, 1.5, -5), Vector3(1, 3, 1), Color(0.25, 0.8, 0.95))
    for i in range(5):
        _box("Practice obstacle %d" % i, Vector3(-6 + i * 3, 0.4, -14), Vector3(1.5, 0.8, 1.5), Color(0.95, 0.55, 0.25))

func _box(label: String, pos: Vector3, size: Vector3, color: Color) -> StaticBody3D:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    mesh.material_override = material
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)
    return body

func _make_player() -> void:
    player = CharacterBody3D.new()
    player.name = "Player"
    player.position = Vector3(0, 1, 3)
    player.set_script(PLAYER_SCRIPT)
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.42
    capsule.height = 1.5
    var mesh := MeshInstance3D.new()
    mesh.name = "PlayerMesh"
    mesh.name = "PlayerMesh"
    mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = _downy_color_value()
    mesh.material_override = mat
    mesh.position.y = 0.75
    player.add_child(mesh)
    var collision := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.42
    capsule_shape.height = 1.5
    collision.name = "PlayerCollision"
    collision.name = "PlayerCollision"
    collision.shape = capsule_shape
    collision.position.y = 0.75
    player.add_child(collision)
    add_child(player)

func _make_camera() -> void:
    camera = Camera3D.new()
    camera.position = Vector3(0, 4.2, 8)
    camera.rotation_degrees = Vector3(-15, 0, 0)
    player.add_child(camera)
    camera.current = true

func _make_hud() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(ui)

    var top_bar := PanelContainer.new()
    top_bar.position = Vector2(18, 14)
    top_bar.size = Vector2(1244, 76)
    ui.add_child(top_bar)
    lobby_hud_nodes.append(top_bar)
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 18)
    top_bar.add_child(top_row)

    var profile_box := VBoxContainer.new()
    profile_box.custom_minimum_size = Vector2(300, 0)
    top_row.add_child(profile_box)
    var title := Label.new()
    title.text = "DOWN TEST"
    title.add_theme_font_size_override("font_size", 25)
    profile_box.add_child(title)
    var profile_line := Label.new()
    profile_line.text = player_name + "  •  " + selected_nameplate
    profile_line.add_theme_font_size_override("font_size", 14)
    profile_box.add_child(profile_line)

    var progression_box := VBoxContainer.new()
    progression_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(progression_box)
    xp_label = Label.new()
    xp_label.add_theme_font_size_override("font_size", 15)
    progression_box.add_child(xp_label)
    xp_bar = ProgressBar.new()
    xp_bar.custom_minimum_size = Vector2(220, 18)
    xp_bar.min_value = 0.0
    xp_bar.max_value = 1.0
    progression_box.add_child(xp_bar)
    _refresh_xp()

    currency_label = Label.new()
    currency_label.custom_minimum_size = Vector2(390, 40)
    currency_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    currency_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    currency_label.add_theme_font_size_override("font_size", 19)
    top_row.add_child(currency_label)
    _refresh_currency()

    status_label = Label.new()
    status_label.text = "LOBBY  •  VYBER SI, CO BUDEŠ HRÁT"
    status_label.position = Vector2(270, 104)
    status_label.size = Vector2(600, 28)
    status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status_label.add_theme_font_size_override("font_size", 16)
    ui.add_child(status_label)
    lobby_hud_nodes.append(status_label)

    var nav_panel := PanelContainer.new()
    nav_panel.position = Vector2(18, 112)
    nav_panel.size = Vector2(205, 500)
    ui.add_child(nav_panel)
    lobby_hud_nodes.append(nav_panel)
    var nav := VBoxContainer.new()
    nav.add_theme_constant_override("separation", 8)
    nav_panel.add_child(nav)
    _add_nav_button(nav, "POSTAVA", "DOWNY")
    _add_nav_button(nav, "KAMARÁDI", "DOWŇÁCI")
    _add_nav_button(nav, "PASS", "PASS")
    _add_nav_button(nav, "SKINY", "SKINS")
    _add_nav_button(nav, "OBCHOD", "SHOP")
    _add_nav_button(nav, "ODMĚNY", "DAILY")
    _add_nav_button(nav, "DALŠÍ", "MORE")
    _add_nav_button(nav, "PROFIL", "PROFILE")
    _add_nav_button(nav, "NASTAVENÍ", "SETTINGS")

    section_panel = PanelContainer.new()
    section_panel.position = Vector2(245, 155)
    section_panel.size = Vector2(560, 440)
    section_panel.custom_minimum_size = Vector2(560, 440)
    ui.add_child(section_panel)
    lobby_hud_nodes.append(section_panel)
    section_panel.visible = false

    var section_close := Button.new()
    section_close.text = "ZAVŘÍT  ✕"
    section_close.position = Vector2(650, 164)
    section_close.size = Vector2(140, 42)
    section_close.pressed.connect(func():
        section_panel.visible = false
    )
    ui.add_child(section_close)
    lobby_hud_nodes.append(section_close)

    var party_card := PanelContainer.new()
    party_card.position = Vector2(245, 545)
    party_card.size = Vector2(390, 92)
    ui.add_child(party_card)
    lobby_hud_nodes.append(party_card)
    var party_row := HBoxContainer.new()
    party_card.add_child(party_row)
    var party_text := Label.new()
    party_text.text = "TVOJE PARTA\n＋  Pozvi dowňáky do týmu"
    party_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    party_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    party_text.add_theme_font_size_override("font_size", 17)
    party_row.add_child(party_text)
    var party_button := Button.new()
    party_button.text = "POZVAT"
    party_button.custom_minimum_size = Vector2(105, 54)
    party_button.pressed.connect(_show_section.bind("DOWŇÁCI"))
    party_row.add_child(party_button)

    var mode_card := PanelContainer.new()
    mode_card.position = Vector2(820, 520)
    mode_card.size = Vector2(440, 116)
    ui.add_child(mode_card)
    lobby_hud_nodes.append(mode_card)
    var mode_row := HBoxContainer.new()
    mode_card.add_child(mode_row)
    var mode_info := VBoxContainer.new()
    mode_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    mode_row.add_child(mode_info)
    var mode_title := Label.new()
    mode_title.text = "ZÁVOD"
    mode_title.add_theme_font_size_override("font_size", 25)
    mode_info.add_child(mode_title)
    var mode_subtitle := Label.new()
    mode_subtitle.text = "Překážková aréna  •  mapa se vylosuje"
    mode_subtitle.add_theme_font_size_override("font_size", 14)
    mode_info.add_child(mode_subtitle)

    var play_button := Button.new()
    play_button.text = "HRÁT!"
    play_button_node = play_button
    play_button.custom_minimum_size = Vector2(170, 82)
    play_button.add_theme_font_size_override("font_size", 34)
    play_button.pressed.connect(func():
        section_panel.visible = false
        play_button_node.visible = false
        map_selection_ready = false
        map_selection_button.text = "LOSOVAT MAPU"
        map_selection_button.disabled = false
        map_selection_label.text = "PŘIPRAVEN?"
        map_selection_overlay.visible = true
    )
    mode_row.add_child(play_button)
    lobby_hud_nodes.append(play_button)

    var joystick := Control.new()
    joystick.set_script(JOYSTICK_SCRIPT)
    joystick.anchor_left = 0.0
    joystick.anchor_right = 0.0
    joystick.anchor_top = 1.0
    joystick.anchor_bottom = 1.0
    joystick.offset_left = 28
    joystick.offset_top = -205
    joystick.offset_right = 208
    joystick.offset_bottom = -25
    ui.add_child(joystick)
    race_controls.append(joystick)
    race_controls.append(_add_touch_button(ui, "SKRČIT", Vector2(-270, -100), "crouch"))
    race_controls.append(_add_touch_button(ui, "SKOČIT", Vector2(-150, -100), "jump"))
    for control in race_controls:
        control.visible = false

    loading_overlay = Control.new()
    loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    loading_overlay.visible = false
    loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    ui.add_child(loading_overlay)
    var loading_bg := ColorRect.new()
    loading_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    loading_bg.color = Color(0.10, 0.06, 0.20, 0.98)
    loading_overlay.add_child(loading_bg)

    var loading_title_label := Label.new()
    loading_title_label.text = "PŘIPRAV SE!"
    loading_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    loading_title_label.anchor_left = 0.5
    loading_title_label.anchor_right = 0.5
    loading_title_label.anchor_top = 0.18
    loading_title_label.anchor_bottom = 0.18
    loading_title_label.offset_left = -300
    loading_title_label.offset_right = 300
    loading_title_label.offset_top = -25
    loading_title_label.offset_bottom = 35
    loading_title_label.add_theme_font_size_override("font_size", 38)
    loading_overlay.add_child(loading_title_label)
    loading_title = loading_title_label

    var crown_label := Label.new()
    crown_label.text = "👑"
    crown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    crown_label.anchor_left = 0.5
    crown_label.anchor_right = 0.5
    crown_label.anchor_top = 0.34
    crown_label.anchor_bottom = 0.34
    crown_label.offset_left = -100
    crown_label.offset_right = 100
    crown_label.offset_top = -70
    crown_label.offset_bottom = 70
    crown_label.add_theme_font_size_override("font_size", 100)
    loading_overlay.add_child(crown_label)

    var chosen_downy := Label.new()
    chosen_downy.text = "●"
    chosen_downy.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    chosen_downy.anchor_left = 0.5
    chosen_downy.anchor_right = 0.5
    chosen_downy.anchor_top = 0.52
    chosen_downy.anchor_bottom = 0.52
    chosen_downy.offset_left = -100
    chosen_downy.offset_right = 100
    chosen_downy.offset_top = -45
    chosen_downy.offset_bottom = 65
    chosen_downy.add_theme_font_size_override("font_size", 92)
    chosen_downy.add_theme_color_override("font_color", Color(0.45, 0.78, 1.0))
    loading_overlay.add_child(chosen_downy)

    var downy_name := Label.new()
    downy_name.text = "ZÁKLADNÍ DOWNY"
    downy_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    downy_name.anchor_left = 0.5
    downy_name.anchor_right = 0.5
    downy_name.anchor_top = 0.68
    downy_name.anchor_bottom = 0.68
    downy_name.offset_left = -260
    downy_name.offset_right = 260
    downy_name.offset_top = -15
    downy_name.offset_bottom = 35
    downy_name.add_theme_font_size_override("font_size", 24)
    loading_overlay.add_child(downy_name)

    loading_progress = ProgressBar.new()
    loading_progress.anchor_left = 0.5
    loading_progress.anchor_right = 0.5
    loading_progress.anchor_top = 0.80
    loading_progress.anchor_bottom = 0.80
    loading_progress.offset_left = -230
    loading_progress.offset_right = 230
    loading_progress.offset_top = -12
    loading_progress.offset_bottom = 18
    loading_progress.min_value = 0
    loading_progress.max_value = 100
    loading_overlay.add_child(loading_progress)

    var loading_caption := Label.new()
    loading_caption.text = "NAČÍTÁNÍ ZÁVODU..."
    loading_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    loading_caption.anchor_left = 0.5
    loading_caption.anchor_right = 0.5
    loading_caption.anchor_top = 0.85
    loading_caption.anchor_bottom = 0.85
    loading_caption.offset_left = -250
    loading_caption.offset_right = 250
    loading_caption.offset_top = -5
    loading_caption.offset_bottom = 35
    loading_caption.add_theme_font_size_override("font_size", 20)
    loading_overlay.add_child(loading_caption)

    # Samostatná obrazovka losování mapy mezi lobby a závodem.
    map_selection_overlay = Control.new()
    map_selection_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    map_selection_overlay.visible = false
    map_selection_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
    ui.add_child(map_selection_overlay)

    var selection_bg := ColorRect.new()
    selection_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    selection_bg.color = Color(0.055, 0.035, 0.12, 0.97)
    map_selection_overlay.add_child(selection_bg)

    var selection_panel := PanelContainer.new()
    selection_panel.anchor_left = 0.5
    selection_panel.anchor_right = 0.5
    selection_panel.anchor_top = 0.5
    selection_panel.anchor_bottom = 0.5
    selection_panel.offset_left = -300
    selection_panel.offset_right = 300
    selection_panel.offset_top = -220
    selection_panel.offset_bottom = 220
    map_selection_overlay.add_child(selection_panel)

    var selection_content := VBoxContainer.new()
    selection_content.alignment = BoxContainer.ALIGNMENT_CENTER
    selection_content.add_theme_constant_override("separation", 22)
    selection_panel.add_child(selection_content)

    var selection_title := Label.new()
    selection_title.text = "PŘÍPRAVA ZÁVODU"
    selection_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    selection_title.add_theme_font_size_override("font_size", 34)
    selection_content.add_child(selection_title)

    var selection_hint := Label.new()
    selection_hint.text = "VYBEREME NÁHODNOU MAPU"
    selection_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    selection_hint.add_theme_font_size_override("font_size", 19)
    selection_content.add_child(selection_hint)

    map_selection_label = Label.new()
    map_selection_label.text = "PŘIPRAVEN?"
    map_selection_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    map_selection_label.custom_minimum_size = Vector2(0, 100)
    map_selection_label.add_theme_font_size_override("font_size", 30)
    selection_content.add_child(map_selection_label)

    map_selection_button = Button.new()
    map_selection_button.text = "LOSOVAT MAPU"
    map_selection_button.custom_minimum_size = Vector2(300, 70)
    map_selection_button.add_theme_font_size_override("font_size", 26)
    map_selection_button.pressed.connect(_on_map_selection_button)
    selection_content.add_child(map_selection_button)

    var selection_back := Button.new()
    selection_back.text = "ZPĚT DO LOBBY"
    selection_back.custom_minimum_size = Vector2(300, 52)
    selection_back.pressed.connect(func():
        map_selection_overlay.visible = false
        section_panel.visible = false
        play_button_node.visible = true
    )
    selection_content.add_child(selection_back)


func _t(key: String) -> String:
    var words := {
        "cs": {"SETTINGS":"NASTAVENÍ","LANGUAGE_HINT":"Vyber jazyk hry:","PLAY":"HRÁT!","LOBBY_STATUS":"LOBBY  •  Pohyb: joystick  •  Skrčit: tlačítko  •  Skočit: tlačítko","LEVEL":"LEVEL","READY":"PŘIPRAV SE!","LOADING":"Načítání závodu...","DOWNY":"DOWNY","DOWŇÁCI":"DOWŇÁCI","PASS":"PASS","SKINS":"SKINS"},
        "en": {"SETTINGS":"SETTINGS","LANGUAGE_HINT":"Choose the game language:","PLAY":"PLAY!","LOBBY_STATUS":"LOBBY  •  Move: joystick  •  Crouch: button  •  Jump: button","LEVEL":"LEVEL","READY":"GET READY!","LOADING":"Loading race...","DOWNY":"DOWNYS","DOWŇÁCI":"FRIENDS","PASS":"PASS","SKINS":"SKINS"},
        "de": {"SETTINGS":"EINSTELLUNGEN","LANGUAGE_HINT":"Spiel sprache auswählen:","PLAY":"SPIELEN!","LOBBY_STATUS":"LOBBY  •  Bewegen: Joystick  •  Ducken: Taste  •  Springen: Taste","LEVEL":"LEVEL","READY":"MACH DICH BEREIT!","LOADING":"Rennen wird geladen...","DOWNY":"DOWNYS","DOWŇÁCI":"FREUNDE","PASS":"PASS","SKINS":"SKINS"},
        "fr": {"SETTINGS":"PARAMÈTRES","LANGUAGE_HINT":"Choisis la langue du jeu :","PLAY":"JOUER !","LOBBY_STATUS":"LOBBY  •  Bouger : joystick  •  S'accroupir : bouton  •  Sauter : bouton","LEVEL":"NIVEAU","READY":"PRÉPARE-TOI !","LOADING":"Chargement de la course...","DOWNY":"DOWNYS","DOWŇÁCI":"AMIS","PASS":"PASS","SKINS":"SKINS"},
        "it": {"SETTINGS":"IMPOSTAZIONI","LANGUAGE_HINT":"Scegli la lingua del gioco:","PLAY":"GIOCA!","LOBBY_STATUS":"LOBBY  •  Muovi: joystick  •  Abbassati: pulsante  •  Salta: pulsante","LEVEL":"LIVELLO","READY":"PREPARATI!","LOADING":"Caricamento gara...","DOWNY":"DOWNY","DOWŇÁCI":"AMICI","PASS":"PASS","SKINS":"SKIN"},
        "es": {"SETTINGS":"AJUSTES","LANGUAGE_HINT":"Elige el idioma del juego:","PLAY":"¡JUGAR!","LOBBY_STATUS":"LOBBY  •  Mover: joystick  •  Agacharse: botón  •  Saltar: botón","LEVEL":"NIVEL","READY":"¡PREPÁRATE!","LOADING":"Cargando carrera...","DOWNY":"DOWNYS","DOWŇÁCI":"AMIGOS","PASS":"PASE","SKINS":"ASPECTOS"},
        "ja": {"SETTINGS":"設定","LANGUAGE_HINT":"ゲームの言語を選択：","PLAY":"プレイ！","LOBBY_STATUS":"ロビー  •  移動：ジョイスティック  •  しゃがむ：ボタン  •  ジャンプ：ボタン","LEVEL":"レベル","READY":"準備して！","LOADING":"レースを読み込み中...","DOWNY":"ダウニー","DOWŇÁCI":"フレンド","PASS":"パス","SKINS":"スキン"},
        "uk": {"SETTINGS":"НАЛАШТУВАННЯ","LANGUAGE_HINT":"Вибери мову гри:","PLAY":"ГРАТИ!","LOBBY_STATUS":"ЛОБІ  •  Рух: джойстик  •  Присісти: кнопка  •  Стрибок: кнопка","LEVEL":"РІВЕНЬ","READY":"ПРИГОТУЙСЯ!","LOADING":"Завантаження гонки...","DOWNY":"ДАУНІ","DOWŇÁCI":"ДРУЗІ","PASS":"ПАС","SKINS":"СКІНИ"},
        "ru": {"SETTINGS":"НАСТРОЙКИ","LANGUAGE_HINT":"Выбери язык игры:","PLAY":"ИГРАТЬ!","LOBBY_STATUS":"ЛОББИ  •  Движение: джойстик  •  Присесть: кнопка  •  Прыжок: кнопка","LEVEL":"УРОВЕНЬ","READY":"ПРИГОТОВЬСЯ!","LOADING":"Загрузка гонки...","DOWNY":"ДАУНИ","DOWŇÁCI":"ДРУЗЬЯ","PASS":"ПАСС","SKINS":"СКИНЫ"}
    }
    return str(words.get(language_code, words["cs"]).get(key, key))

func _add_nav_button(parent: VBoxContainer, caption: String, section: String) -> void:
    var button := Button.new()
    button.text = _t(section) if section != "SETTINGS" else "⚙ " + _t("SETTINGS")
    nav_button_nodes.append(button)
    button.custom_minimum_size = Vector2(180, 62)
    button.add_theme_font_size_override("font_size", 21)
    button.set_meta("section", section)
    button.pressed.connect(_play_sfx.bind(620.0))
    button.pressed.connect(_show_section.bind(section))
    parent.add_child(button)

func _show_section(section: String) -> void:
    current_section = section
    if section_panel != null:
        section_panel.visible = true
    if section_content != null and is_instance_valid(section_content):
        section_content.queue_free()
    var panel_box := VBoxContainer.new()
    panel_box.add_theme_constant_override("separation", 12)
    section_panel.add_child(panel_box)
    section_content = panel_box

    var heading := Label.new()
    heading.text = _t(section)
    heading.add_theme_font_size_override("font_size", 28)
    panel_box.add_child(heading)

    match section:
        "SHOP":
            _add_info(panel_box, "TAJNÝ OBCHOD  •  nabídka se mění každý den")
            var secret_names := ["ZLATÉ MÁVNUTÍ","NEONOVÁ AURA","HVĚZDNÝ PÁD","TANČÍCÍ DOWNY"]
            var day_number := int(Time.get_unix_time_from_system() / 86400.0)
            var secret_item: String = secret_names[day_number % secret_names.size()]
            _add_info(panel_box, "Dnešní limitovaná nabídka: " + secret_item + "  •  2 500 coinů")
            var secret_buy := Button.new()
            secret_buy.text = "KOUPIT TAJNOU NABÍDKU" if secret_shop_claim_date != _today_string() else "DNES JIŽ ZAKOUPENO"
            secret_buy.disabled = secret_shop_claim_date == _today_string()
            panel_box.add_child(secret_buy)
            secret_buy.pressed.connect(func():
                if secret_shop_claim_date == _today_string():
                    return
                if coins < 2500:
                    _add_info(panel_box, "Nemáš dost coinů na tajnou nabídku.")
                    return
                coins -= 2500
                secret_shop_claim_date = _today_string()
                shop_owned.append("secret_" + _today_string())
                secret_buy.text = "DNES JIŽ ZAKOUPENO"
                secret_buy.disabled = true
                _refresh_currency()
                _save_progress()
            )
            _add_info(panel_box, "COINY = běžné doplňky  •  GEMY = vzácnější doplňky")
            _add_info(panel_box, "Skiny se tady nekupují. Skiny jsou pouze za Downpointy.")
            var shop_items := [
                {"id":"emote_wave","name":"Emot: Mávnutí","currency":"coins","cost":5000},
                {"id":"victory_pose","name":"Vítězná póza","currency":"coins","cost":10000},
                {"id":"fall_effect","name":"Efekt pádu: hvězdičky","currency":"coins","cost":15000},
                {"id":"rare_emote","name":"Vzácný emot","currency":"gems","cost":50},
                {"id":"downy_aura","name":"Aura kolem Downyho","currency":"gems","cost":100},
                {"id":"pass_bonus","name":"Bonusová stránka PASSU","currency":"gems","cost":150}
            ]
            var shop_scroll := ScrollContainer.new()
            shop_scroll.custom_minimum_size = Vector2(480, 250)
            shop_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
            panel_box.add_child(shop_scroll)
            var shop_list := VBoxContainer.new()
            shop_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            shop_scroll.add_child(shop_list)
            for item in shop_items:
                var shop_row := HBoxContainer.new()
                shop_list.add_child(shop_row)
                var item_label := Label.new()
                var cost_text := "%d coinů" % int(item.cost) if item.currency == "coins" else "%d gemů" % int(item.cost)
                item_label.text = str(item.name) + "  •  " + cost_text
                item_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                item_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                shop_row.add_child(item_label)
                var buy_button := Button.new()
                buy_button.text = "VLASTNÍŠ" if shop_owned.has(item.id) else "KOUPIT"
                buy_button.disabled = shop_owned.has(item.id)
                shop_row.add_child(buy_button)
                buy_button.pressed.connect(func():
                    if shop_owned.has(item.id):
                        return
                    if item.currency == "coins":
                        if coins < int(item.cost):
                            item_label.text = str(item.name) + "  •  Nemáš dost coinů"
                            return
                        coins -= int(item.cost)
                    else:
                        if gems < int(item.cost):
                            item_label.text = str(item.name) + "  •  Nemáš dost gemů"
                            return
                        gems -= int(item.cost)
                    shop_owned.append(item.id)
                    buy_button.text = "VLASTNÍŠ"
                    buy_button.disabled = true
                    item_label.text = str(item.name) + "  •  ZAKOUPENO"
                    _refresh_currency()
                    _save_progress()
                )
        "MORE":
            _add_info(panel_box, "DALŠÍ HERNÍ FUNKCE")
            var extra_names := ["DENNÍ ÚKOLY","TRUHLY","EMOTY","ÚSPĚCHY","TROFEJE A LIGY","JMENOVKY","STATISTIKY MAP","UPRAVIT DOWNYHO"]
            var extra_ids := ["TASKS","CHESTS","EMOTES","ACHIEVEMENTS","TROPHIES","NAMEPLATES","MAP_STATS","CUSTOMIZE"]
            for i in range(extra_names.size()):
                var more_button := Button.new()
                more_button.text = extra_names[i]
                more_button.custom_minimum_size = Vector2(360, 42)
                panel_box.add_child(more_button)
                more_button.pressed.connect(_show_section.bind(extra_ids[i]))
        "TASKS":
            _ensure_daily_tasks()
            _add_info(panel_box, "Splň úkoly a získej odměny. Úkoly se obnovují každý den.")
            var task_defs := [
                {"name":"Dokonči 1 závod","goal":1,"reward_coins":500,"reward_dp":25},
                {"name":"Dokonči 3 závody","goal":3,"reward_coins":1000,"reward_dp":50},
                {"name":"Vyhraj 1 závod","goal":1,"reward_gems":5,"reward_dp":25}
            ]
            for i in range(task_defs.size()):
                var task: Dictionary = task_defs[i]
                var task_row := HBoxContainer.new()
                panel_box.add_child(task_row)
                var task_label := Label.new()
                task_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                task_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
                task_label.text = "%s  (%d/%d)" % [task.name, int(task_progress[i]), int(task.goal)]
                task_row.add_child(task_label)
                var task_claim := Button.new()
                task_claim.text = "VYZVEDNUTO" if daily_task_claimed.has(i) else "VYZVEDNOUT"
                task_claim.disabled = daily_task_claimed.has(i) or int(task_progress[i]) < int(task.goal)
                task_row.add_child(task_claim)
                task_claim.pressed.connect(_claim_daily_task.bind(i, task, task_claim, task_label))
        "CHESTS":
            _add_info(panel_box, "TAJEMNÁ TRUHLA stojí 10 000 coinů.")
            _add_info(panel_box, "Šance na tajemný skin je přesně 1 %. Skin dostane vlastní vzhled v další úpravě.")
            var chest_button := Button.new()
            chest_button.text = "OTEVŘÍT TRUHLU  •  10 000 COINŮ"
            chest_button.custom_minimum_size = Vector2(380, 58)
            panel_box.add_child(chest_button)
            var chest_result := Label.new()
            chest_result.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(chest_result)
            chest_button.pressed.connect(func():
                chest_result.text = _open_chest()
                _refresh_currency()
                _save_progress()
            )
        "EMOTES":
            _add_info(panel_box, "Vyber emot, který chceš používat. Zatím se zobrazí jako hláška.")
            for emote in ["MÁVNUTÍ","VÍTĚZNÁ PÓZA","TANEC","SMÍCH"]:
                var emote_button := Button.new()
                emote_button.text = ("✓  " if selected_emote == emote else "") + emote
                panel_box.add_child(emote_button)
                emote_button.pressed.connect(func():
                    selected_emote = emote
                    _save_progress()
                    _show_section("EMOTES")
                )
            var use_emote := Button.new()
            use_emote.text = "POUŽÍT EMOT"
            panel_box.add_child(use_emote)
            use_emote.pressed.connect(func(): status_label.text = player_name + " používá emot: " + selected_emote)
        "ACHIEVEMENTS":
            _add_info(panel_box, "Za splněné úspěchy získáš jednorázové odměny.")
            var achievements := [
                {"id":"first_win","name":"První vítězství","goal":wins >= 1,"reward":"500 coinů"},
                {"id":"ten_wins","name":"10 vítězství","goal":wins >= 10,"reward":"10 gemů"},
                {"id":"dp_hunter","name":"500 Downpointů","goal":downpoints >= 500,"reward":"1000 coinů"},
                {"id":"level_ten","name":"Level 10","goal":level >= 10,"reward":"25 Downpointů"}
            ]
            for achievement in achievements:
                var ach_row := HBoxContainer.new()
                panel_box.add_child(ach_row)
                var ach_label := Label.new()
                ach_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                ach_label.text = str(achievement.name) + "  •  " + str(achievement.reward)
                ach_row.add_child(ach_label)
                var ach_button := Button.new()
                ach_button.text = "VYZVEDNUTO" if achievement_claimed.has(achievement.id) else ("VYZVEDNOUT" if achievement.goal else "ZAMČENO")
                ach_button.disabled = not achievement.goal or achievement_claimed.has(achievement.id)
                ach_row.add_child(ach_button)
                ach_button.pressed.connect(_claim_achievement.bind(achievement, ach_button))
        "TROPHIES":
            _add_info(panel_box, "Za každé vítězství získáš 1 trofej.")
            _add_info(panel_box, "Tvoje trofeje: %d" % trophies)
            var league := "BRONZOVÁ LIGA" if trophies < 10 else ("STŘÍBRNÁ LIGA" if trophies < 30 else ("ZLATÁ LIGA" if trophies < 60 else "DIAMANTOVÁ LIGA"))
            _add_info(panel_box, "Aktuální liga: " + league)
            _add_info(panel_box, "Další hranice: 10 / 30 / 60 trofejí")
        "NAMEPLATES":
            _add_info(panel_box, "Jmenovky se odemykají podle počtu trofejí.")
            var plates := ["ZÁKLADNÍ","ZÁVODNÍK","VÍTĚZ","ŠAMPION"]
            for i in range(plates.size()):
                var plate: String = plates[i]
                var unlocked: bool = i == 0 or trophies >= [0, 10, 30, 60][i]
                var plate_button := Button.new()
                plate_button.text = ("✓ " if selected_nameplate == plate else "") + plate + ("  •  ODEMČENO" if unlocked else "  •  ZAMČENO")
                plate_button.disabled = not unlocked
                panel_box.add_child(plate_button)
                plate_button.pressed.connect(func():
                    selected_nameplate = plate
                    _save_progress()
                    _show_section("NAMEPLATES")
                )
        "MAP_STATS":
            _add_info(panel_box, "Dokončení a nejlepší časy na mapách.")
            var stat_names := ["BUMPER RUN","DVEŘNÍ BLUDIŠTĚ","SKÁKACÍ OSTROVY","KLIČKOVANÁ CESTA"]
            for i in range(stat_names.size()):
                var best_text := "zatím žádný" if float(map_best_times[i]) <= 0.0 else "%.2f s" % float(map_best_times[i])
                _add_info(panel_box, "%s  •  Dokončení: %d  •  Nejlepší čas: %s" % [stat_names[i], int(map_wins[i]), best_text])
        "CUSTOMIZE":
            _add_info(panel_box, "Změň barvu svého Downyho.")
            for color_name in ["MODRÁ","ČERVENÁ","ZELENÁ","FIALOVÁ","ŽLUTÁ"]:
                var color_button := Button.new()
                color_button.text = ("✓ " if selected_downy_color == color_name else "") + color_name
                panel_box.add_child(color_button)
                color_button.pressed.connect(func():
                    selected_downy_color = color_name
                    _apply_downy_color()
                    _save_progress()
                    _show_section("CUSTOMIZE")
                )
        "SETTINGS":
            _add_info(panel_box, _t("LANGUAGE_HINT"))
            _add_info(panel_box, "HLAVNÍ HLASITOST")
            var master_slider := HSlider.new()
            master_slider.min_value = 0.0
            master_slider.max_value = 1.0
            master_slider.step = 0.05
            master_slider.value = master_volume
            master_slider.custom_minimum_size = Vector2(360, 35)
            panel_box.add_child(master_slider)
            _add_info(panel_box, "HLASITOST HUDBY")
            var music_slider := HSlider.new()
            music_slider.min_value = 0.0
            music_slider.max_value = 1.0
            music_slider.step = 0.05
            music_slider.value = music_volume
            music_slider.custom_minimum_size = Vector2(360, 35)
            panel_box.add_child(music_slider)
            var mute_check := CheckBox.new()
            mute_check.text = "VYPNOUT ZVUK"
            mute_check.button_pressed = sound_muted
            panel_box.add_child(mute_check)
            master_slider.value_changed.connect(func(value: float):
                master_volume = value
                _apply_audio_settings()
                _save_progress()
            )
            music_slider.value_changed.connect(func(value: float):
                music_volume = value
                _apply_audio_settings()
                _save_progress()
            )
            mute_check.toggled.connect(func(value: bool):
                sound_muted = value
                _apply_audio_settings()
                _save_progress()
            )
            var language_picker := OptionButton.new()
            language_picker.custom_minimum_size = Vector2(360, 52)
            var language_names := ["Čeština", "English", "Deutsch", "Français", "Italiano", "Español", "日本語", "Українська", "Русский"]
            var language_codes := ["cs", "en", "de", "fr", "it", "es", "ja", "uk", "ru"]
            for language_name in language_names:
                language_picker.add_item(language_name)
            language_picker.select(maxi(0, language_codes.find(language_code)))
            panel_box.add_child(language_picker)
            language_picker.item_selected.connect(func(index: int):
                language_code = language_codes[index]
                for nav_button in nav_button_nodes:
                    var nav_section := str(nav_button.get_meta("section", ""))
                    nav_button.text = _t(nav_section) if nav_section != "SETTINGS" else "⚙ " + _t("SETTINGS")
                if play_button_node != null:
                    play_button_node.text = _t("PLAY")
                _save_progress()
                _show_section("SETTINGS")
                _refresh_xp()
                status_label.text = _t("LOBBY_STATUS")
            )
        "DAILY":
            _add_info(panel_box, "Denní odměnu můžeš vyzvednout jednou za každý den.")
            _add_info(panel_box, "Přihlašovací série: %d dní. Každý 7. den získáš navíc 25 gemů." % daily_streak)
            var daily_button := Button.new()
            daily_button.text = "VYZVEDNOUT DENNÍ ODMĚNU" if daily_claim_date != _today_string() else "DNES UŽ VYZVEDNUTO"
            daily_button.disabled = daily_claim_date == _today_string()
            daily_button.custom_minimum_size = Vector2(360, 58)
            panel_box.add_child(daily_button)
            var daily_status := Label.new()
            daily_status.text = "Odměna: 500 coinů + 25 gemů + 50 Downpointů"
            daily_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(daily_status)
            daily_button.pressed.connect(func():
                if daily_claim_date == _today_string():
                    return
                daily_claim_date = _today_string()
                coins += 500
                gems += 25
                downpoints += 50
                if daily_streak > 0 and daily_streak % 7 == 0:
                    gems += 25
                    daily_status.text = "Sedmidenní série! Bonus +25 gemů přidán."
                daily_button.text = "DNES UŽ VYZVEDNUTO"
                daily_button.disabled = true
                daily_status.text = "Denní odměna připsána! Zítra si můžeš vyzvednout další."
                _refresh_currency()
                _save_progress()
            )
        "MAPS":
            _add_info(panel_box, "Vyber si mapu pro další závod. Výběr se uloží.")
            var map_names := ["BUMPER RUN", "DVEŘNÍ BLUDIŠTĚ", "SKÁKACÍ OSTROVY", "KLIČKOVANÁ CESTA"]
            for i in range(map_names.size()):
                var map_button := Button.new()
                map_button.text = ("✓  " if selected_map_index == i else "   ") + map_names[i]
                map_button.custom_minimum_size = Vector2(360, 48)
                panel_box.add_child(map_button)
                map_button.pressed.connect(func():
                    selected_map_index = i
                    _save_progress()
                    _show_section("MAPS")
                )
            _add_info(panel_box, "Vybraná mapa: " + map_names[selected_map_index])
        "PROFILE":
            _add_info(panel_box, "Tvůj profil hráče v DOWN TEST: ONLINE")
            var name_input := LineEdit.new()
            name_input.text = player_name
            name_input.placeholder_text = "Jméno hráče"
            name_input.custom_minimum_size = Vector2(360, 48)
            panel_box.add_child(name_input)
            var save_name := Button.new()
            save_name.text = "ULOŽIT JMÉNO"
            panel_box.add_child(save_name)
            var profile_stats := Label.new()
            profile_stats.text = "Level: %d\nVýhry: %d\nXP: %.2f / 1.00\nDownpointy: %d" % [level, wins, xp_progress, downpoints]
            profile_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(profile_stats)
            save_name.pressed.connect(func():
                var entered_name := name_input.text.strip_edges()
                if not entered_name.is_empty():
                    player_name = entered_name.left(20)
                    profile_stats.text = "Profil: %s\nJmenovka: %s\nLevel: %d\nVýhry: %d\nTrofeje: %d\nXP: %.2f / 1.00\nDownpointy: %d" % [player_name, selected_nameplate, level, wins, trophies, xp_progress, downpoints]
                    _save_progress()
            )
        "DOWNY":
            _add_info(panel_box, "Vyber si svého Downyho. Zatím je připravený základní avatar.")
            _add_info(panel_box, "V dalších verzích přidáme další postavy a jejich vzhledy.")
            var selected := Button.new()
            selected.text = "ZÁKLADNÍ DOWNY  ✓"
            selected.custom_minimum_size = Vector2(300, 48)
            panel_box.add_child(selected)
        "DOWŇÁCI":
            _add_info(panel_box, "Tvoji kamarádi a pozvánky do party.")
            var friend_input := LineEdit.new()
            friend_input.placeholder_text = "Zadej jméno kamaráda"
            friend_input.custom_minimum_size = Vector2(360, 44)
            panel_box.add_child(friend_input)
            var invite := Button.new()
            invite.text = "POZVAT DO PARTY"
            invite.custom_minimum_size = Vector2(250, 50)
            panel_box.add_child(invite)
            var invite_status := Label.new()
            invite_status.text = "Zatím pouze ukázka rozhraní – online pozvánky ještě nejsou zapojené."
            invite_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(invite_status)
            invite.pressed.connect(func():
                var friend_name := friend_input.text.strip_edges()
                if friend_name.is_empty():
                    invite_status.text = "Nejdřív napiš jméno kamaráda."
                else:
                    invite_status.text = "Pozvánka pro " + friend_name + " bude dostupná po zapojení online hry."
            )
        "PASS":
            _add_info(panel_box, "BEZPLATNÝ DOWN PASS")
            _add_info(panel_box, "Celkem 100 odměn. Každých 10 levelů odemkneš další odměnu.")
            _add_info(panel_box, "Poslední odměna na levelu 1 000 je speciální skin.")
            var scroll := ScrollContainer.new()
            scroll.custom_minimum_size = Vector2(480, 230)
            scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
            panel_box.add_child(scroll)
            var rewards := VBoxContainer.new()
            rewards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            scroll.add_child(rewards)
            for i in range(100):
                var reward_number := i + 1
                var required_level := reward_number * 10
                var row := HBoxContainer.new()
                rewards.add_child(row)
                var reward_text := Label.new()
                if reward_number == 100:
                    reward_text.text = "Odměna 100  •  LEVEL 1000  •  SPECIÁLNÍ SKIN"
                elif reward_number % 2 == 1:
                    reward_text.text = "Odměna %d  •  LEVEL %d  •  500 coinů" % [reward_number, required_level]
                else:
                    reward_text.text = "Odměna %d  •  LEVEL %d  •  25 gemů" % [reward_number, required_level]
                reward_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
                row.add_child(reward_text)
                var claim := Button.new()
                claim.text = "VYZVEDNUTO" if claimed_pass_rewards.has(reward_number) else "VYZVEDNOUT"
                claim.disabled = claimed_pass_rewards.has(reward_number) or level < required_level
                row.add_child(claim)
                var pass_status := Label.new()
                pass_status.add_theme_font_size_override("font_size", 12)
                row.add_child(pass_status)
                claim.pressed.connect(_claim_pass_reward.bind(reward_number, claim, pass_status))
            var pass_status_label := Label.new()
            pass_status_label.text = "Odměny se odemykají podle levelu. Zatím level %d." % level
            pass_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(pass_status_label)
        "SKINS":
            _add_info(panel_box, "Vzhledy pro tvého Downyho.")
            _add_info(panel_box, "Každý skin stojí 10 000 000 Downpointů.")
            _add_info(panel_box, "Skiny získané z truhel: " + (str(chest_skins) if not chest_skins.is_empty() else "zatím žádné"))
            var skin := Button.new()
            skin.text = "KOUPIT SKIN  •  10 000 000 DOWNPOINTŮ"
            skin.custom_minimum_size = Vector2(430, 52)
            panel_box.add_child(skin)
            var skin_status := Label.new()
            skin_status.text = "Za dokončený závod získáš 50 Downpointů."
            skin_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(skin_status)
            skin.pressed.connect(func():
                if downpoints >= 10000000:
                    downpoints -= 10000000
                    _refresh_currency()
                    skin_status.text = "Skin zakoupen!"
                else:
                    skin_status.text = "Ještě nemáš dost Downpointů. Za závod získáš 50."
            )

func _add_info(parent: VBoxContainer, message: String) -> void:
    var label := Label.new()
    label.text = message
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", 17)
    parent.add_child(label)

func _apply_audio_settings() -> void:
    var master_bus := AudioServer.get_bus_index("Master")
    if master_bus >= 0:
        AudioServer.set_bus_mute(master_bus, sound_muted)
        AudioServer.set_bus_volume_db(master_bus, linear_to_db(maxf(master_volume, 0.001)))
    if lobby_music != null:
        lobby_music.volume_db = -12.0 + linear_to_db(maxf(music_volume, 0.001))

func _today_string() -> String:
    var date := Time.get_date_dict_from_system()
    return "%04d-%02d-%02d" % [date.year, date.month, date.day]

func _refresh_currency() -> void:
    if currency_label != null:
        currency_label.text = "🪙 %s     💎 %s     🔵 %s DP" % [str(coins), str(gems), str(downpoints)]

func _refresh_xp() -> void:
    if xp_label != null:
        xp_label.text = _t("LEVEL") + " %d   •   XP %.2f / 1.00" % [level, xp_progress]
    if xp_bar != null:
        xp_bar.value = xp_progress

func _add_win_xp() -> void:
    xp_progress += 0.5
    if xp_progress >= 1.0:
        xp_progress -= 1.0
        level += 1
    _refresh_xp()
    _save_progress()

func _claim_pass_reward(reward_number: int, claim_button: Button, status_label_node: Label) -> void:
    var required_level := reward_number * 10
    if level < required_level or claimed_pass_rewards.has(reward_number):
        return
    claimed_pass_rewards.append(reward_number)
    if reward_number == 100:
        pass_skin_unlocked = true
        status_label_node.text = "Speciální skin z PASSU odemčen!"
    elif reward_number % 2 == 1:
        coins += 500
        status_label_node.text = "Získáváš 500 coinů!"
    else:
        gems += 25
        status_label_node.text = "Získáváš 25 gemů!"
    claim_button.text = "VYZVEDNUTO"
    claim_button.disabled = true
    _refresh_currency()
    _save_progress()

func _save_progress() -> void:
    var config := ConfigFile.new()
    config.set_value("player", "coins", coins)
    config.set_value("player", "gems", gems)
    config.set_value("player", "downpoints", downpoints)
    config.set_value("player", "level", level)
    config.set_value("player", "xp_progress", xp_progress)
    config.set_value("settings", "language", language_code)
    config.set_value("settings", "master_volume", master_volume)
    config.set_value("settings", "music_volume", music_volume)
    config.set_value("settings", "sound_muted", sound_muted)
    config.set_value("player", "name", player_name)
    config.set_value("player", "wins", wins)
    config.set_value("player", "selected_map", selected_map_index)
    config.set_value("daily", "claim_date", daily_claim_date)
    config.set_value("pass", "claimed", claimed_pass_rewards)
    config.set_value("pass", "skin_unlocked", pass_skin_unlocked)
    config.set_value("shop", "owned", shop_owned)
    config.set_value("extras", "chest_skins", chest_skins)
    config.set_value("extras", "selected_nameplate", selected_nameplate)
    config.set_value("extras", "selected_emote", selected_emote)
    config.set_value("extras", "selected_downy_color", selected_downy_color)
    config.set_value("extras", "daily_task_date", daily_task_date)
    config.set_value("extras", "daily_task_claimed", daily_task_claimed)
    config.set_value("extras", "daily_streak", daily_streak)
    config.set_value("extras", "last_login_date", last_login_date)
    config.set_value("extras", "trophies", trophies)
    config.set_value("extras", "map_wins", map_wins)
    config.set_value("extras", "map_best_times", map_best_times)
    config.set_value("extras", "achievement_claimed", achievement_claimed)
    config.set_value("extras", "task_progress", task_progress)
    config.set_value("extras", "secret_shop_claim_date", secret_shop_claim_date)
    config.save("user://down_test_progress.cfg")

func _load_progress() -> void:
    var config := ConfigFile.new()
    if config.load("user://down_test_progress.cfg") != OK:
        return
    coins = int(config.get_value("player", "coins", coins))
    gems = int(config.get_value("player", "gems", gems))
    downpoints = int(config.get_value("player", "downpoints", downpoints))
    level = int(config.get_value("player", "level", level))
    xp_progress = float(config.get_value("player", "xp_progress", xp_progress))
    language_code = str(config.get_value("settings", "language", language_code))
    master_volume = float(config.get_value("settings", "master_volume", master_volume))
    music_volume = float(config.get_value("settings", "music_volume", music_volume))
    sound_muted = bool(config.get_value("settings", "sound_muted", sound_muted))
    player_name = str(config.get_value("player", "name", player_name))
    wins = int(config.get_value("player", "wins", wins))
    selected_map_index = clampi(int(config.get_value("player", "selected_map", selected_map_index)), 0, 3)
    daily_claim_date = str(config.get_value("daily", "claim_date", daily_claim_date))
    var saved_claims: Array = config.get_value("pass", "claimed", [])
    claimed_pass_rewards = saved_claims
    pass_skin_unlocked = bool(config.get_value("pass", "skin_unlocked", false))
    shop_owned = config.get_value("shop", "owned", [])
    chest_skins = config.get_value("extras", "chest_skins", [])
    selected_nameplate = str(config.get_value("extras", "selected_nameplate", selected_nameplate))
    selected_emote = str(config.get_value("extras", "selected_emote", selected_emote))
    selected_downy_color = str(config.get_value("extras", "selected_downy_color", selected_downy_color))
    daily_task_date = str(config.get_value("extras", "daily_task_date", daily_task_date))
    daily_task_claimed = config.get_value("extras", "daily_task_claimed", [])
    daily_streak = int(config.get_value("extras", "daily_streak", daily_streak))
    last_login_date = str(config.get_value("extras", "last_login_date", last_login_date))
    trophies = int(config.get_value("extras", "trophies", trophies))
    map_wins = config.get_value("extras", "map_wins", map_wins)
    map_best_times = config.get_value("extras", "map_best_times", map_best_times)
    achievement_claimed = config.get_value("extras", "achievement_claimed", [])
    task_progress = config.get_value("extras", "task_progress", task_progress)
    secret_shop_claim_date = str(config.get_value("extras", "secret_shop_claim_date", secret_shop_claim_date))

func _add_touch_button(ui: Control, caption: String, offset: Vector2, action: String) -> Button:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(92, 56)
    button.anchor_left = 0.0 if offset.x >= 0 else 1.0
    button.anchor_right = button.anchor_left
    button.anchor_top = 1.0
    button.anchor_bottom = 1.0
    button.offset_left = offset.x
    button.offset_right = offset.x + 92
    button.offset_top = offset.y
    button.offset_bottom = offset.y + 56
    button.button_down.connect(func():
        Input.action_press(action)
        if action == "jump":
            _play_sfx(720.0)
    )
    button.button_up.connect(func(): Input.action_release(action))
    ui.add_child(button)
    return button

func _on_map_selection_button() -> void:
    if not map_selection_ready:
        await _roll_map_selection()
        return
    map_selection_overlay.visible = false
    map_selection_ready = false
    map_selection_button.text = "LOSOVAT MAPU"
    _start_course()

func _roll_map_selection() -> void:
    map_selection_button.disabled = true
    var names := ["BUMPER RUN", "DVEŘNÍ BLUDIŠTĚ", "SKÁKACÍ OSTROVY", "KLIČKOVANÁ CESTA"]
    map_selection_label.text = "LOSOVÁNÍ MAPY..."
    for step in range(18):
        selected_map_index = randi_range(0, names.size() - 1)
        map_selection_label.text = "🎲  " + names[selected_map_index]
        await get_tree().create_timer(0.07 + float(step) * 0.012).timeout
    selected_map_index = randi_range(0, names.size() - 1)
    map_selection_label.text = "VYBRANÁ MAPA:\n" + names[selected_map_index]
    map_selection_button.text = "POTVRDIT A HRÁT"
    map_selection_button.disabled = false
    map_selection_ready = true
    _save_progress()

func _start_course() -> void:
    if course_started:
        return
    course_started = true
    for node in lobby_hud_nodes:
        node.visible = false
    play_button_node.visible = false
    for control in race_controls:
        control.visible = true
    loading_overlay.visible = true
    loading_progress.value = 0
    loading_title.text = _t("READY")
    status_label.text = _t("LOADING")
    for step in range(10):
        await get_tree().create_timer(0.18).timeout
        loading_progress.value = (step + 1) * 10
    loading_overlay.visible = false
    _begin_course()

func _begin_course() -> void:
    player.set("controls_enabled", true)
    status_label.text = "TRÉNINKOVÝ ZÁVOD  •  Dostaň se až na konec!"
    player.global_position = Vector3(0, 1, 5)
    stage_number = selected_map_index
    var stage_names := ["BUMPER RUN", "DVEŘNÍ BLUDIŠTĚ", "SKÁKACÍ OSTROVY", "KLIČKOVANÁ CESTA"]
    stage_name = stage_names[stage_number]
    status_label.text = "LEVEL: " + stage_name + "  •  Dostaň se až na konec!"
    if stage_number == 2:
        _box("Island start pad", Vector3(0, -0.25, 5), Vector3(8, 0.5, 6), Color(0.20, 0.18, 0.35))
    else:
        _box("Course base", Vector3(0, -0.5, -28), Vector3(12, 1, 75), Color(0.20, 0.18, 0.35))
    match stage_number:
        0:
            # Original bumper-style zig-zag obstacle lane.
            for i in range(9):
                var x: float = [-3.0, 2.5, -2.0, 3.0, -3.0, 2.0, -2.5, 3.0, 0.0][i]
                var z := -5.0 - float(i) * 6.0
                _box("Bumper %d" % i, Vector3(x, 0.9, z), Vector3(2.8, 1.8, 2.0), Color(0.98, 0.48, 0.24))
        1:
            # Door maze: alternate openings through tall wall segments.
            for i in range(8):
                var z := -7.0 - float(i) * 7.0
                var opening_left := i % 2 == 0
                var blocked_x := -2.5 if opening_left else 2.5
                _box("Door wall %d" % i, Vector3(blocked_x, 1.4, z), Vector3(5.0, 2.8, 1.2), Color(0.35, 0.72, 0.96))
        2:
            # Floating stepping islands with gaps between platforms.
            for i in range(10):
                var x: float = [-3.0, 2.5, 0.0, -2.5, 3.0][i % 5]
                var z := -6.0 - float(i) * 6.0
                _box("Jump island %d" % i, Vector3(x, 0.25, z), Vector3(3.0, 0.5, 3.0), Color(0.65, 0.42, 0.96))
        3:
            # Narrow path with offset blocks to dodge around.
            for i in range(10):
                var x := 0.0 if i % 2 == 0 else 3.2
                var z := -5.0 - float(i) * 6.0
                _box("Zigzag block %d" % i, Vector3(x, 1.0, z), Vector3(2.0, 2.0, 2.4), Color(0.98, 0.35, 0.62))
    race_started_msec = Time.get_ticks_msec()
    _box("Finish platform", Vector3(0, 0.1, -65), Vector3(10, 0.4, 5), Color(0.2, 0.85, 0.55))
    finish_area = Area3D.new()
    finish_area.position = Vector3(0, 1, -65)
    var finish_shape := CollisionShape3D.new()
    var finish_box := BoxShape3D.new()
    finish_box.size = Vector3(10, 3, 5)
    finish_shape.shape = finish_box
    finish_area.add_child(finish_shape)
    add_child(finish_area)
    finish_area.body_entered.connect(_on_finish)

func _on_finish(body: Node3D) -> void:
    if body == player:
        last_race_time = float(Time.get_ticks_msec() - race_started_msec) / 1000.0
        downpoints += 50
        wins += 1
        trophies += 1
        map_wins[stage_number] = int(map_wins[stage_number]) + 1
        if float(map_best_times[stage_number]) <= 0.0 or last_race_time < float(map_best_times[stage_number]):
            map_best_times[stage_number] = last_race_time
        _update_task_progress()
        _add_win_xp()
        _play_sfx(880.0)
        _refresh_currency()
        status_label.text = "VÝHRA: " + stage_name + "  •  +0,50 XP a 50 Downpointů!"
        course_started = false
        player.set("controls_enabled", false)
        for node in lobby_hud_nodes:
            node.visible = true
        section_panel.visible = true
        for control in race_controls:
            control.visible = false
        player.global_position = Vector3(0, 1, 3)
        _show_results()
        _save_progress()

func _process(_delta: float) -> void:
    if course_started and player != null and player.global_position.y < -10.0:
        _play_sfx(160.0)
        player.global_position = Vector3(0, 1, 5)
        player.velocity = Vector3.ZERO
        status_label.text = "Spadl jsi! Zkus překážku znovu."


func _update_login_streak() -> void:
    var today := _today_string()
    if last_login_date == today:
        return
    var yesterday_unix := int(Time.get_unix_time_from_system()) - 86400
    var yesterday := Time.get_date_dict_from_unix_time(yesterday_unix)
    var yesterday_text := "%04d-%02d-%02d" % [yesterday.year, yesterday.month, yesterday.day]
    daily_streak = daily_streak + 1 if last_login_date == yesterday_text else 1
    last_login_date = today
    _save_progress()

func _ensure_daily_tasks() -> void:
    if daily_task_date != _today_string():
        daily_task_date = _today_string()
        daily_task_claimed = []
        task_progress = [0, 0, 0]
        _save_progress()

func _update_task_progress() -> void:
    _ensure_daily_tasks()
    task_progress[0] = mini(1, int(task_progress[0]) + 1)
    task_progress[1] = mini(3, int(task_progress[1]) + 1)
    task_progress[2] = mini(1, int(task_progress[2]) + 1)

func _claim_daily_task(index: int, task: Dictionary, button: Button, label: Label) -> void:
    _ensure_daily_tasks()
    if daily_task_claimed.has(index) or int(task_progress[index]) < int(task.goal):
        return
    daily_task_claimed.append(index)
    coins += int(task.get("reward_coins", 0))
    gems += int(task.get("reward_gems", 0))
    downpoints += int(task.get("reward_dp", 0))
    button.text = "VYZVEDNUTO"
    button.disabled = true
    label.text = str(task.name) + "  •  SPLNĚNO!"
    _refresh_currency()
    _save_progress()

func _open_chest() -> String:
    if coins < 10000:
        return "Nemáš dost coinů. Potřebuješ 10 000."
    coins -= 10000
    var roll := randi_range(1, 100)
    if roll == 1:
        var skin_name := "TAJEMNÝ SKIN " + str(chest_skins.size() + 1)
        chest_skins.append(skin_name)
        _play_sfx(1200.0)
        return "NEUVĚŘITELNÉ! Získal jsi %s! Šance byla 1 %%." % skin_name
    if roll <= 46:
        coins += 5000
        return "Získal jsi zpět 5 000 coinů!"
    if roll <= 71:
        downpoints += 25
        return "Získal jsi 25 Downpointů!"
    if roll <= 91:
        gems += 10
        return "Získal jsi 10 gemů!"
    coins += 1000
    return "Získal jsi bonus 1 000 coinů!"

func _claim_achievement(achievement: Dictionary, button: Button) -> void:
    if achievement_claimed.has(achievement.id) or not achievement.goal:
        return
    achievement_claimed.append(achievement.id)
    match str(achievement.id):
        "first_win": coins += 500
        "ten_wins": gems += 10
        "dp_hunter": coins += 1000
        "level_ten": downpoints += 25
    button.text = "VYZVEDNUTO"
    button.disabled = true
    _refresh_currency()
    _save_progress()

func _downy_color_value() -> Color:
    match selected_downy_color:
        "ČERVENÁ": return Color(0.95, 0.28, 0.32)
        "ZELENÁ": return Color(0.30, 0.85, 0.48)
        "FIALOVÁ": return Color(0.68, 0.38, 0.95)
        "ŽLUTÁ": return Color(0.98, 0.82, 0.24)
        _: return Color(0.45, 0.78, 1.0)

func _apply_downy_color() -> void:
    if player == null:
        return
    var mesh := player.get_node_or_null("PlayerMesh") as MeshInstance3D
    if mesh != null:
        var material := StandardMaterial3D.new()
        material.albedo_color = _downy_color_value()
        mesh.material_override = material

func _show_results() -> void:
    _show_section("RESULTS")
    _add_info(section_content, "ZÁVOD DOKONČEN!")
    _add_info(section_content, "Mapa: %s" % stage_name)
    _add_info(section_content, "Čas: %.2f sekund" % last_race_time)
    _add_info(section_content, "Odměny: +50 Downpointů  •  +0,50 XP  •  +1 trofej")
    _add_info(section_content, "Celkem výher: %d  •  Trofeje: %d" % [wins, trophies])
    var again := Button.new()
    again.text = "HRÁT ZNOVU"
    section_content.add_child(again)
    again.pressed.connect(_start_course)
    var lobby := Button.new()
    lobby.text = "ZPĚT DO LOBBY"
    section_content.add_child(lobby)
    lobby.pressed.connect(func():
        _show_section("DOWNY")
        status_label.text = "LOBBY"
        play_button_node.visible = true
    )

func _play_sfx(frequency: float) -> void:
    if sound_muted or master_volume <= 0.0:
        return
    var rate := 22050
    var count := 2205
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    for i in range(count):
        var t := float(i) / float(rate)
        var envelope := 1.0 - float(i) / float(count)
        var sample := sin(TAU * frequency * t) * envelope * 0.22
        bytes.encode_s16(i * 2, int(sample * 32767.0))
    var stream := AudioStreamWAV.new()
    stream.format = AudioStreamWAV.FORMAT_16_BITS
    stream.mix_rate = rate
    stream.data = bytes
    var sound := AudioStreamPlayer.new()
    sound.stream = stream
    sound.volume_db = -8.0
    add_child(sound)
    sound.finished.connect(sound.queue_free)
    sound.play()
