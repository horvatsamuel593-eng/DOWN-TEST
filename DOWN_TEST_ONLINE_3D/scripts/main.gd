extends Node3D

const PLAYER_SCRIPT := preload("res://scripts/player.gd")

var player: CharacterBody3D
var camera: Camera3D
var status_label: Label
var course_started := false
var course_nodes: Array[Node] = []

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
    var title := Label.new()
    title.text = "DOWN TEST: ONLINE"
    title.position = Vector2(24, 18)
    title.add_theme_font_size_override("font_size", 28)
    layer.add_child(title)
    status_label = Label.new()
    status_label.text = "LOBBY  •  Pohyb: WASD / šipky  •  Skok: mezerník"
    status_label.position = Vector2(24, 58)
    status_label.add_theme_font_size_override("font_size", 17)
    layer.add_child(status_label)

    var play_button := Button.new()
    play_button.text = "PLAY"
    play_button.position = Vector2(24, 100)
    play_button.custom_minimum_size = Vector2(180, 58)
    play_button.add_theme_font_size_override("font_size", 24)
    play_button.pressed.connect(_start_course)
    layer.add_child(play_button)

    _add_touch_button(layer, "◀", Vector2(28, -112), "move_left")
    _add_touch_button(layer, "▶", Vector2(148, -112), "move_right")
    _add_touch_button(layer, "▲", Vector2(88, -172), "move_forward")
    _add_touch_button(layer, "▼", Vector2(88, -52), "move_back")
    _add_touch_button(layer, "SKOK", Vector2(-150, -100), "jump")

func _add_touch_button(layer: CanvasLayer, caption: String, offset: Vector2, action: String) -> void:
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
    layer.add_child(button)

func _start_course() -> void:
    if course_started:
        return
    course_started = true
    status_label.text = "TRÉNINKOVÝ ZÁVOD  •  Dostaň se až na konec!"
    for node in get_tree().get_nodes_in_group("lobby_only"):
        node.queue_free()
    var start := player.global_position
    player.global_position = Vector3(0, 1, 5)
    _box("Course base", Vector3(0, -0.5, -28), Vector3(12, 1, 75), Color(0.20, 0.18, 0.35))
    for i in range(8):
        var x := [-3.0, 2.5, -2.0, 3.0, -3.0, 2.0, -2.5, 3.0][i]
        var z := -5.0 - float(i) * 7.0
        var obstacle := _box("Jump obstacle %d" % i, Vector3(x, 0.8, z), Vector3(2.5, 1.6, 2.5), Color(0.98, 0.48 + float(i) * 0.035, 0.24))
        obstacle.add_to_group("course_obstacles")
    _box("Finish platform", Vector3(0, 0.1, -65), Vector3(10, 0.4, 5), Color(0.2, 0.85, 0.55))

func _process(_delta: float) -> void:
    if player != null and status_label != null and not course_started:
        pass
