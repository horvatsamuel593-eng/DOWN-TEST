extends Node3D

var questions: Array[Dictionary] = [
    {"q": "KOLIK JE 2 + 2?", "answers": ["3", "4", "5"], "correct": 1, "fact": "Správně! 2 + 2 = 4."},
    {"q": "KTERÁ BARVA VZNIKNE SMÍCHÁNÍM MODRÉ A ŽLUTÉ?", "answers": ["ZELENÁ", "FIALOVÁ", "ORANŽOVÁ"], "correct": 0, "fact": "Modrá a žlutá vytvoří zelenou."},
    {"q": "KTERÁ PLANETA JE NEJBLIŽE SLUNCI?", "answers": ["ZEMĚ", "MARS", "MERKUR"], "correct": 2, "fact": "Merkur je nejblíže Slunci."}
]

var round_index := 0
var score := 0
var answered := false
var title_label: Label
var question_label: Label
var info_label: Label
var score_label: Label
var progress_label: Label
var answer_buttons: Array[Button] = []
var next_button: Button
var stage_root: Node3D

func _ready() -> void:
    _build_stage()
    _build_ui()
    _show_question()

func _build_stage() -> void:
    var world := WorldEnvironment.new()
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.035, 0.018, 0.11)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.62, 0.55, 0.9)
    env.ambient_light_energy = 0.9
    world.environment = env
    add_child(world)

    var camera := Camera3D.new()
    camera.position = Vector3(0, 5.2, 13.5)
    camera.look_at(Vector3(0, 1.8, -1.5), Vector3.UP)
    camera.current = true
    add_child(camera)

    var key_light := DirectionalLight3D.new()
    key_light.rotation_degrees = Vector3(-48, -22, 0)
    key_light.light_energy = 1.1
    add_child(key_light)

    _make_box("Stage floor", Vector3(0, -0.45, 0), Vector3(24, 0.8, 24), Color(0.10, 0.055, 0.22))
    _make_box("Main stage", Vector3(0, 0.25, -3.2), Vector3(13, 0.7, 5.0), Color(0.34, 0.12, 0.62))
    _make_box("Back wall", Vector3(0, 3.1, -6.3), Vector3(17, 6.2, 0.5), Color(0.075, 0.035, 0.17))
    _make_box("Neon sign panel", Vector3(0, 4.1, -5.95), Vector3(8.8, 1.55, 0.22), Color(0.23, 0.07, 0.42))
    _make_box("Left podium", Vector3(-4.3, 1.1, -2.4), Vector3(1.7, 2.2, 1.5), Color(0.14, 0.55, 0.88))
    _make_box("Right podium", Vector3(4.3, 1.1, -2.4), Vector3(1.7, 2.2, 1.5), Color(0.9, 0.24, 0.62))
    _make_box("Center podium", Vector3(0, 1.45, -2.0), Vector3(2.2, 2.9, 1.7), Color(0.46, 0.22, 0.82))

    for i in range(7):
        var x := -7.0 + float(i) * 2.33
        var lamp := OmniLight3D.new()
        lamp.position = Vector3(x, 5.4, -4.7)
        lamp.light_color = [Color(0.65, 0.3, 1.0), Color(0.2, 0.75, 1.0), Color(1.0, 0.25, 0.62)][i % 3]
        lamp.light_energy = 1.4
        lamp.omni_range = 8.0
        add_child(lamp)

    _make_downy(Vector3(0, 0.1, 1.0))
    _make_audience()

func _make_box(label: String, pos: Vector3, size: Vector3, color: Color) -> void:
    var body := StaticBody3D.new()
    body.name = label
    body.position = pos
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = size
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    mat.metallic = 0.12
    mat.roughness = 0.48
    mesh.material_override = mat
    body.add_child(mesh)
    var collision := CollisionShape3D.new()
    var shape := BoxShape3D.new()
    shape.size = size
    collision.shape = shape
    body.add_child(collision)
    add_child(body)

func _make_downy(pos: Vector3) -> void:
    var root := Node3D.new()
    root.position = pos
    add_child(root)
    var body := MeshInstance3D.new()
    var capsule := CapsuleMesh.new()
    capsule.radius = 0.48
    capsule.height = 1.75
    body.mesh = capsule
    body.position.y = 0.9
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.36, 0.72, 1.0)
    mat.metallic = 0.08
    body.material_override = mat
    root.add_child(body)
    var face := MeshInstance3D.new()
    var face_mesh := SphereMesh.new()
    face_mesh.radius = 0.105
    face_mesh.height = 0.21
    face.mesh = face_mesh
    face.position = Vector3(-0.17, 1.12, 0.43)
    face.material_override = _material(Color.WHITE)
    root.add_child(face)
    var face2 := MeshInstance3D.new()
    face2.mesh = face_mesh
    face2.position = Vector3(0.17, 1.12, 0.43)
    face2.material_override = _material(Color.WHITE)
    root.add_child(face2)

func _make_audience() -> void:
    for row in range(2):
        for i in range(13):
            var x := -7.2 + float(i) * 1.2
            var y := 0.45 + float(row) * 0.75
            var z := -7.1 - float(row) * 1.1
            var person := MeshInstance3D.new()
            var capsule := CapsuleMesh.new()
            capsule.radius = 0.22
            capsule.height = 0.75
            person.mesh = capsule
            person.position = Vector3(x, y, z)
            person.material_override = _material([Color(0.95,0.38,0.6), Color(0.28,0.72,0.98), Color(0.7,0.48,0.98), Color(0.35,0.85,0.58)][(i + row) % 4])
            add_child(person)

func _material(color: Color) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = color
    return mat

func _build_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var ui := Control.new()
    ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    layer.add_child(ui)

    var top := PanelContainer.new()
    top.position = Vector2(22, 18)
    top.size = Vector2(1236, 74)
    ui.add_child(top)
    var top_row := HBoxContainer.new()
    top_row.add_theme_constant_override("separation", 20)
    top.add_child(top_row)

    title_label = Label.new()
    title_label.text = "DOWN TEST SHOW"
    title_label.add_theme_font_size_override("font_size", 30)
    title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    top_row.add_child(title_label)

    progress_label = Label.new()
    progress_label.text = "KOLO 1 / 3"
    progress_label.add_theme_font_size_override("font_size", 22)
    top_row.add_child(progress_label)

    score_label = Label.new()
    score_label.text = "BODY: 0"
    score_label.add_theme_font_size_override("font_size", 22)
    top_row.add_child(score_label)

    var card := PanelContainer.new()
    card.position = Vector2(160, 405)
    card.size = Vector2(960, 270)
    ui.add_child(card)
    var content := VBoxContainer.new()
    content.add_theme_constant_override("separation", 12)
    card.add_child(content)

    question_label = Label.new()
    question_label.text = "VÍTEJ V SOUTĚŽI!"
    question_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    question_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    question_label.add_theme_font_size_override("font_size", 29)
    question_label.custom_minimum_size = Vector2(0, 64)
    content.add_child(question_label)

    info_label = Label.new()
    info_label.text = "Vyber správnou odpověď a získej body."
    info_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    info_label.add_theme_font_size_override("font_size", 18)
    content.add_child(info_label)

    var answers_row := HBoxContainer.new()
    answers_row.add_theme_constant_override("separation", 14)
    content.add_child(answers_row)
    for i in range(3):
        var button := Button.new()
        button.custom_minimum_size = Vector2(0, 82)
        button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        button.add_theme_font_size_override("font_size", 22)
        button.pressed.connect(_choose_answer.bind(i))
        answers_row.add_child(button)
        answer_buttons.append(button)

    next_button = Button.new()
    next_button.text = "DALŠÍ KOLO"
    next_button.custom_minimum_size = Vector2(0, 48)
    next_button.add_theme_font_size_override("font_size", 20)
    next_button.visible = false
    next_button.pressed.connect(_next_round)
    content.add_child(next_button)

func _show_question() -> void:
    answered = false
    var item: Dictionary = questions[round_index]
    question_label.text = str(item.q)
    info_label.text = "Vyber správnou odpověď!"
    progress_label.text = "KOLO %d / %d" % [round_index + 1, questions.size()]
    score_label.text = "BODY: %d" % score
    next_button.visible = false
    for i in range(answer_buttons.size()):
        answer_buttons[i].text = str(item.answers[i])
        answer_buttons[i].disabled = false
        answer_buttons[i].visible = true

func _choose_answer(choice: int) -> void:
    if answered:
        return
    answered = true
    var item: Dictionary = questions[round_index]
    var correct := int(item.correct)
    if choice == correct:
        score += 100
        info_label.text = "SPRÁVNĚ! +100 BODŮ  •  " + str(item.fact)
        answer_buttons[choice].text = "✓  " + str(item.answers[choice])
    else:
        info_label.text = "TENTOKRÁT NE! Správně je: " + str(item.answers[correct])
        answer_buttons[choice].text = "✕  " + str(item.answers[choice])
        answer_buttons[correct].text = "✓  " + str(item.answers[correct])
    score_label.text = "BODY: %d" % score
    for button in answer_buttons:
        button.disabled = true
    next_button.text = "VÝSLEDKY" if round_index == questions.size() - 1 else "DALŠÍ KOLO"
    next_button.visible = true

func _next_round() -> void:
    if round_index < questions.size() - 1:
        round_index += 1
        _show_question()
    else:
        _show_final()

func _show_final() -> void:
    question_label.text = "SOUTĚŽ DOKONČENA!"
    info_label.text = "Získal jsi %d z %d bodů. Skvělá práce!" % [score, questions.size() * 100]
    progress_label.text = "FINÁLE"
    next_button.text = "HRÁT ZNOVU"
    next_button.pressed.disconnect(_next_round)
    next_button.pressed.connect(_restart)
    next_button.visible = true
    for button in answer_buttons:
        button.visible = false

func _restart() -> void:
    round_index = 0
    score = 0
    next_button.pressed.disconnect(_restart)
    next_button.pressed.connect(_next_round)
    _show_question()
