extends CharacterBody3D

## Protagonista - Fase 1: movimento base, camera in terza persona, salto e
## integrazione del modello 3D importato da Blender (eli.glb).
##
## Il modello e' mantenuto separato dalla logica dentro il nodo CharacterModel,
## cosi' in futuro sara' facile sostituirlo o pilotare un AnimationPlayer/
## AnimationTree senza toccare fisica e input. Al momento il file non contiene
## animazioni, quindi il movimento applica un lieve bob/tilt procedurale.
##
## Controlli (hard-coded in questo scaffold, nessun Input Map richiesto):
##   W A S D   movimento
##   Shift     sprint (consuma stamina)
##   Spazio    salto (azione builtin "ui_accept")
##   Mouse     rotazione camera (Esc per liberare/ricatturare il cursore)

signal slug_collected(slug_data: SlugData)

@export_group("Movimento")
@export var walk_speed: float = 4.0
@export var run_speed: float = 7.5
@export var jump_velocity: float = 4.5
@export var acceleration: float = 10.0
@export var air_acceleration: float = 3.0

@export_group("Stamina")
@export var max_stamina: float = 100.0
@export var stamina_drain_per_sec: float = 20.0
@export var stamina_regen_per_sec: float = 15.0
@export var min_stamina_to_sprint: float = 5.0

@export_group("Camera")
@export var mouse_sensitivity: float = 0.003
@export var pitch_min_deg: float = -60.0
@export var pitch_max_deg: float = 70.0

@export_group("Animazione (procedurale)")
@export var walk_bob_speed: float = 6.0
@export var walk_bob_height: float = 0.05
@export var walk_sway_deg: float = 2.5
@export var move_lean_deg: float = 5.0
@export var idle_breathe_amplitude: float = 0.012
@export var idle_breathe_speed: float = 1.8
@export var animation_smoothing: float = 10.0

@onready var camera_pivot: Node3D = $CameraPivot
@onready var character_model: Node3D = $CharacterModel
@onready var belt_capsules: SlugBelt = $CharacterModel/BeltCapsules

var current_stamina: float
var walk_cycle_time: float = 0.0
var collected_slugs: Array[SlugData] = []
var _skip_mouse_motion: bool = true
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	current_stamina = max_stamina
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_skip_mouse_motion = true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_skip_mouse_motion = true

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if _skip_mouse_motion:
			_skip_mouse_motion = false
			return
		# Yaw sul corpo (cosi' il movimento segue sempre la direzione della camera),
		# pitch solo sul pivot della camera.
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera_pivot.rotate_x(-event.relative.y * mouse_sensitivity)
		var pivot_rotation := camera_pivot.rotation
		pivot_rotation.x = clamp(
			pivot_rotation.x, deg_to_rad(pitch_min_deg), deg_to_rad(pitch_max_deg)
		)
		camera_pivot.rotation = pivot_rotation


func _physics_process(delta: float) -> void:
	_apply_gravity(delta)
	_handle_jump()
	_handle_movement(delta)
	move_and_slide()
	_update_character_animation(delta)


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func _handle_jump() -> void:
	if is_on_floor() and Input.is_action_just_pressed("ui_accept"):
		velocity.y = jump_velocity


func _get_raw_input_dir() -> Vector2:
	var dir := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_W):
		dir.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S):
		dir.y += 1.0
	if Input.is_physical_key_pressed(KEY_A):
		dir.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D):
		dir.x += 1.0
	return dir.normalized()


func _handle_movement(delta: float) -> void:
	var input_dir := _get_raw_input_dir()
	var direction := (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	var is_moving := direction.length() > 0.0

	var wants_to_sprint := (
		Input.is_physical_key_pressed(KEY_SHIFT) and current_stamina > min_stamina_to_sprint
	)
	var target_speed := run_speed if (wants_to_sprint and is_moving) else walk_speed

	if wants_to_sprint and is_moving:
		current_stamina = max(0.0, current_stamina - stamina_drain_per_sec * delta)
	else:
		current_stamina = min(max_stamina, current_stamina + stamina_regen_per_sec * delta)

	var accel := acceleration if is_on_floor() else air_acceleration

	if is_moving:
		velocity.x = move_toward(velocity.x, direction.x * target_speed, accel * delta * target_speed)
		velocity.z = move_toward(velocity.z, direction.z * target_speed, accel * delta * target_speed)
	else:
		velocity.x = move_toward(velocity.x, 0.0, accel * delta * walk_speed)
		velocity.z = move_toward(velocity.z, 0.0, accel * delta * walk_speed)


func _update_character_animation(delta: float) -> void:
	var horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var local_velocity := transform.basis.inverse() * velocity
	var is_walking := is_on_floor() and horizontal_speed > 0.2
	var blend := clampf(animation_smoothing * delta, 0.0, 1.0)

	var target_y := 0.0
	var target_pitch := 0.0
	var target_roll := 0.0

	if is_walking:
		var speed_ratio := horizontal_speed / walk_speed
		walk_cycle_time += delta * walk_bob_speed * speed_ratio
		target_y = absf(sin(walk_cycle_time)) * walk_bob_height * minf(speed_ratio, 1.4)
		target_pitch = clampf(local_velocity.z / run_speed, -1.0, 1.0) * deg_to_rad(move_lean_deg)
		target_roll = (
			-clampf(local_velocity.x / run_speed, -1.0, 1.0) * deg_to_rad(move_lean_deg)
			+ sin(walk_cycle_time) * deg_to_rad(walk_sway_deg)
		)
	elif is_on_floor():
		walk_cycle_time = 0.0
		var idle_time := Time.get_ticks_msec() / 1000.0
		target_y = sin(idle_time * idle_breathe_speed) * idle_breathe_amplitude
	else:
		walk_cycle_time = 0.0
		target_pitch = clampf(local_velocity.z / run_speed, -1.0, 1.0) * deg_to_rad(move_lean_deg)
		target_roll = -clampf(local_velocity.x / run_speed, -1.0, 1.0) * deg_to_rad(move_lean_deg)

	character_model.position.y = lerpf(character_model.position.y, target_y, blend)
	character_model.rotation.x = lerpf(character_model.rotation.x, target_pitch, blend)
	character_model.rotation.z = lerpf(character_model.rotation.z, target_roll, blend)


func collect_slug(data: SlugData) -> void:
	if data == null:
		return
	collected_slugs.append(data)
	if belt_capsules != null:
		belt_capsules.add_capsule(data.element)
	slug_collected.emit(data)


func has_slug(slug_id: StringName) -> bool:
	for s in collected_slugs:
		if s.id == slug_id:
			return true
	return false
