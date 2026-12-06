extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")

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

func _ready() -> void:
    _setup_input()
    _make_world()
    _make_lobby()
    _make_player()
    _make_camera()
    _make_hud()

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

func _add_key_action(action: String, key: Key) -> void:
    if not InputMap.has_action(action):
        InputMap.add_action(action)
    var event := InputEventKey.new()
    event.physical_keycode = key
    InputMap.action_add_event(action, event)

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
    mesh.mesh = capsule
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.45, 0.78, 1.0)
    mesh.material_override = mat
    mesh.position.y = 0.75
    player.add_child(mesh)
    var collision := CollisionShape3D.new()
    var capsule_shape := CapsuleShape3D.new()
    capsule_shape.radius = 0.42
    capsule_shape.height = 1.5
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

    var title := Label.new()
    title.text = "DOWN TEST: ONLINE"
    title.position = Vector2(24, 16)
    title.add_theme_font_size_override("font_size", 30)
    ui.add_child(title)

    currency_label = Label.new()
    currency_label.position = Vector2(760, 20)
    currency_label.size = Vector2(490, 38)
    currency_label.add_theme_font_size_override("font_size", 19)
    ui.add_child(currency_label)
    _refresh_currency()

    status_label = Label.new()
    status_label.text = "LOBBY  •  Pohyb: WASD / šipky  •  Skok: mezerník"
    status_label.position = Vector2(24, 62)
    status_label.add_theme_font_size_override("font_size", 16)
    ui.add_child(status_label)

    var nav := VBoxContainer.new()
    nav.position = Vector2(24, 145)
    nav.custom_minimum_size = Vector2(190, 0)
    nav.add_theme_constant_override("separation", 12)
    ui.add_child(nav)
    _add_nav_button(nav, "DOWNY", "DOWNY")
    _add_nav_button(nav, "DOWŇÁCI", "DOWŇÁCI")
    _add_nav_button(nav, "PASS", "PASS")
    _add_nav_button(nav, "SKINS", "SKINS")

    section_panel = PanelContainer.new()
    section_panel.position = Vector2(245, 145)
    section_panel.custom_minimum_size = Vector2(540, 390)
    section_panel.size = Vector2(540, 390)
    ui.add_child(section_panel)
    _show_section("DOWNY")

    var play_button := Button.new()
    play_button.text = "HRÁT!"
    play_button.position = Vector2(850, 560)
    play_button.custom_minimum_size = Vector2(300, 90)
    play_button.add_theme_font_size_override("font_size", 34)
    play_button.pressed.connect(_start_course)
    ui.add_child(play_button)

    _add_touch_button(ui, "◀", Vector2(28, -112), "move_left")
    _add_touch_button(ui, "▶", Vector2(148, -112), "move_right")
    _add_touch_button(ui, "▲", Vector2(88, -172), "move_forward")
    _add_touch_button(ui, "▼", Vector2(88, -52), "move_back")
    _add_touch_button(ui, "SKOK", Vector2(-150, -100), "jump")

func _add_nav_button(parent: VBoxContainer, caption: String, section: String) -> void:
    var button := Button.new()
    button.text = caption
    button.custom_minimum_size = Vector2(180, 62)
    button.add_theme_font_size_override("font_size", 21)
    button.pressed.connect(_show_section.bind(section))
    parent.add_child(button)

func _show_section(section: String) -> void:
    if section_content != null and is_instance_valid(section_content):
        section_content.queue_free()
    var panel_box := VBoxContainer.new()
    panel_box.add_theme_constant_override("separation", 12)
    section_panel.add_child(panel_box)
    section_content = panel_box

    var heading := Label.new()
    heading.text = section
    heading.add_theme_font_size_override("font_size", 28)
    panel_box.add_child(heading)

    match section:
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
            _add_info(panel_box, "Všechny úrovně jsou zdarma. Odměny jsou coiny a gemy.")
            _add_info(panel_box, "Úroveň 1: 1 000 coinů")
            _add_info(panel_box, "Úroveň 2: 50 gemů")
            _add_info(panel_box, "Úroveň 3: 2 000 coinů")
            _add_info(panel_box, "Úroveň 4: 100 gemů")
            _add_info(panel_box, "KONEC PASSU: exkluzivní skin")
            var claim := Button.new()
            claim.text = "VYZVEDNOUT BEZPLATNÉ ODMĚNY"
            claim.custom_minimum_size = Vector2(330, 52)
            claim.disabled = free_pass_claimed
            panel_box.add_child(claim)
            var pass_status := Label.new()
            pass_status.text = "Ukázkový pass: odměny lze vyzvednout jednou."
            pass_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(pass_status)
            claim.pressed.connect(func():
                if not free_pass_claimed:
                    coins += 3000
                    gems += 150
                    free_pass_claimed = true
                    _refresh_currency()
                    claim.disabled = true
                    pass_status.text = "Coiny a gemy vyzvednuty! Skin na konci passu je zatím ukázková odměna."
            )
        "SKINS":
            _add_info(panel_box, "Vzhledy pro tvého Downyho.")
            _add_info(panel_box, "Každý skin stojí 10 000 000 Downpointů.")
            var skin := Button.new()
            skin.text = "KOUPIT SKIN  •  10 000 000 DOWNPOINTŮ"
            skin.custom_minimum_size = Vector2(430, 52)
            panel_box.add_child(skin)
            var skin_status := Label.new()
            skin_status.text = "Za dokončený závod získáš 100 Downpointů."
            skin_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
            panel_box.add_child(skin_status)
            skin.pressed.connect(func():
                if downpoints >= 10000000:
                    downpoints -= 10000000
                    _refresh_currency()
                    skin_status.text = "Skin zakoupen!"
                else:
                    skin_status.text = "Ještě nemáš dost Downpointů. Za závod získáš 100."
            )

func _add_info(parent: VBoxContainer, message: String) -> void:
    var label := Label.new()
    label.text = message
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.add_theme_font_size_override("font_size", 17)
    parent.add_child(label)

func _refresh_currency() -> void:
    if currency_label != null:
        currency_label.text = "🪙 %s     💎 %s     🔵 %s DP" % [str(coins), str(gems), str(downpoints)]

func _add_touch_button(ui: Control, caption: String, offset: Vector2, action: String) -> void:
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
    button.button_down.connect(func(): Input.action_press(action))
    button.button_up.connect(func(): Input.action_release(action))
    ui.add_child(button)

func _start_course() -> void:
    if course_started:
        return
    course_started = true
    status_label.text = "TRÉNINKOVÝ ZÁVOD  •  Dostaň se až na konec!"
    section_panel.visible = false
    player.global_position = Vector3(0, 1, 5)
    _box("Course base", Vector3(0, -0.5, -28), Vector3(12, 1, 75), Color(0.20, 0.18, 0.35))
    for i in range(8):
        var x := [-3.0, 2.5, -2.0, 3.0, -3.0, 2.0, -2.5, 3.0][i]
        var z := -5.0 - float(i) * 7.0
        _box("Jump obstacle %d" % i, Vector3(x, 0.8, z), Vector3(2.5, 1.6, 2.5), Color(0.98, 0.48 + float(i) * 0.035, 0.24))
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
        downpoints += 100
        _refresh_currency()
        status_label.text = "CÍL! Získáváš 100 Downpointů. Vrať se do lobby a zahraj znovu."
        course_started = false
        section_panel.visible = true
        player.global_position = Vector3(0, 1, 3)

func _process(_delta: float) -> void:
    pass
