extends CharacterBody3D

const SPEED := 7.0
const JUMP_VELOCITY := 8.0
const GRAVITY := 22.0

func _physics_process(delta: float) -> void:
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = JUMP_VELOCITY

    var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
    var direction := Vector3(input.x, 0, input.y)
    if direction.length() > 0.1:
        direction = direction.normalized()
        velocity.x = direction.x * SPEED
        velocity.z = direction.z * SPEED
        rotation.y = lerp_angle(rotation.y, atan2(-direction.x, -direction.z), delta * 10.0)
    else:
        velocity.x = move_toward(velocity.x, 0, SPEED * 5.0 * delta)
        velocity.z = move_toward(velocity.z, 0, SPEED * 5.0 * delta)
    move_and_slide()
