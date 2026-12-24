extends CharacterBody3D

## Protagonista - Fase 1 (scaffold): movimento base, camera in terza persona,
## salto, e ora un modellino low-poly (non piu' la capsula nuda) con un ciclo
## di camminata procedurale (niente AnimationPlayer: solo trigonometria,
## cosi' e' facile da leggere/modificare senza un editor di animazioni).
##
## NB sul design: il modellino e' uno stile originale "giovane avventuriero
## delle caverne" (berretto, occhialini, gilet) ispirato all'archetipo dello
## slinger protagonista, non una replica del design di un personaggio
## esistente con copyright: colori e forme sono pensati per essere
## rimpiazzati facilmente da un modello definitivo in seguito.
##
## Controlli (hard-coded in questo scaffold, nessun Input Map richiesto):
##   W A S D   movimento
##   Shift     sprint (consuma stamina)
##   Spazio    salto (azione builtin "ui_accept")
##   Mouse     rotazione camera (Esc per liberare/ricatturare il cursore)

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
@export var walk_cycle_speed: float = 6.0
@export var walk_swing_amplitude_deg: float = 35.0
@export var idle_sway_amplitude_deg: float = 3.0
@export var idle_sway_speed: float = 1.5

@onready var camera_pivot: Node3D = $CameraPivot
@onready var left_leg_pivot: Node3D = $CharacterModel/LeftLegPivot
@onready var right_leg_pivot: Node3D = $CharacterModel/RightLegPivot
@onready var left_arm_pivot: Node3D = $CharacterModel/LeftArmPivot
@onready var right_arm_pivot: Node3D = $CharacterModel/RightArmPivot

var current_stamina: float
var walk_cycle_time: float = 0.0
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")


func _ready() -> void:
	current_stamina = max_stamina
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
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
	var is_walking := is_on_floor() and horizontal_speed > 0.2

	if is_walking:
		# Il ciclo accelera con la velocita' reale, cosi' lo sprint "allunga il passo".
		walk_cycle_time += delta * walk_cycle_speed * (horizontal_speed / walk_speed)
		var swing := sin(walk_cycle_time) * deg_to_rad(walk_swing_amplitude_deg)
		left_leg_pivot.rotation.x = swing
		right_leg_pivot.rotation.x = -swing
		left_arm_pivot.rotation.x = -swing
		right_arm_pivot.rotation.x = swing
	else:
		walk_cycle_time = 0.0
		left_leg_pivot.rotation.x = 0.0
		right_leg_pivot.rotation.x = 0.0
		var idle_time := Time.get_ticks_msec() / 1000.0
		var sway := sin(idle_time * idle_sway_speed) * deg_to_rad(idle_sway_amplitude_deg)
		left_arm_pivot.rotation.x = sway
		right_arm_pivot.rotation.x = -sway
