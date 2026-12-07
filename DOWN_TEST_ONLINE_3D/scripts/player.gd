extends CharacterBody3D

const SPEED := 7.0
const JUMP_VELOCITY := 8.0
const GRAVITY := 22.0
var is_crouching := false
var controls_enabled := false

func _physics_process(delta: float) -> void:
    if not controls_enabled:
        velocity = Vector3.ZERO
        return
    _set_crouching(Input.is_action_pressed("crouch"))
    if not is_on_floor():
        velocity.y -= GRAVITY * delta
    elif Input.is_action_just_pressed("jump"):
        velocity.y = JUMP_VELOCITY
        if get_parent().has_method("_play_sfx"):
            get_parent().call("_play_sfx", 720.0)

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

func _set_crouching(should_crouch: bool) -> void:
    if is_crouching == should_crouch:
        return
    is_crouching = should_crouch
    var mesh := get_node_or_null("PlayerMesh") as MeshInstance3D
    var collision := get_node_or_null("PlayerCollision") as CollisionShape3D
    if mesh != null:
        mesh.scale.y = 0.62 if is_crouching else 1.0
    if collision != null:
        collision.position.y = 0.48 if is_crouching else 0.75
        var capsule := collision.shape as CapsuleShape3D
        if capsule != null:
            capsule.height = 0.95 if is_crouching else 1.5
