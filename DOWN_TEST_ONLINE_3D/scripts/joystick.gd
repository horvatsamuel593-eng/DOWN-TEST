extends Control

const RADIUS := 76.0
const DEAD_ZONE := 0.22
var finger_active := false
var stick_position := Vector2.ZERO

func _ready() -> void:
    custom_minimum_size = Vector2(180, 180)
    mouse_filter = Control.MOUSE_FILTER_STOP
    queue_redraw()

func _draw() -> void:
    var center := size * 0.5
    draw_circle(center, RADIUS, Color(0.10, 0.08, 0.16, 0.62))
    draw_arc(center, RADIUS, 0.0, TAU, 48, Color(0.78, 0.65, 1.0, 0.9), 4.0)
    draw_circle(center + stick_position, 34.0, Color(0.70, 0.48, 1.0, 0.92))
    draw_arc(center + stick_position, 34.0, 0.0, TAU, 32, Color(1, 1, 1, 0.9), 3.0)

func _gui_input(event: InputEvent) -> void:
    if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
        finger_active = event.pressed
        if finger_active:
            _move_stick(event.position)
        else:
            _reset_stick()
        accept_event()
    elif event is InputEventMouseMotion and finger_active:
        _move_stick(event.position)
        accept_event()
    elif event is InputEventScreenTouch:
        finger_active = event.pressed
        if finger_active:
            _move_stick(event.position)
        else:
            _reset_stick()
        accept_event()
    elif event is InputEventScreenDrag and finger_active:
        _move_stick(event.position)
        accept_event()

func _move_stick(local_position: Vector2) -> void:
    var center := size * 0.5
    var offset := local_position - center
    if offset.length() > RADIUS:
        offset = offset.normalized() * RADIUS
    stick_position = offset
    _apply_actions(offset)
    queue_redraw()

func _apply_actions(offset: Vector2) -> void:
    _release_directions()
    if offset.length() < RADIUS * DEAD_ZONE:
        return
    if offset.x < -RADIUS * DEAD_ZONE:
        Input.action_press("move_left")
    if offset.x > RADIUS * DEAD_ZONE:
        Input.action_press("move_right")
    if offset.y < -RADIUS * DEAD_ZONE:
        Input.action_press("move_forward")
    if offset.y > RADIUS * DEAD_ZONE:
        Input.action_press("move_back")

func _release_directions() -> void:
    Input.action_release("move_left")
    Input.action_release("move_right")
    Input.action_release("move_forward")
    Input.action_release("move_back")

func _reset_stick() -> void:
    finger_active = false
    stick_position = Vector2.ZERO
    _release_directions()
    queue_redraw()
