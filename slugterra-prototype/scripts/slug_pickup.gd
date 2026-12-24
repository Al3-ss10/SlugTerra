extends Area3D

## Oggetto raccoglibile generico guidato da una risorsa SlugData.
## Per default si raccoglie passandoci sopra (auto-pickup), ma e' possibile
## attivare require_interact per richiedere la pressione del tasto E.

signal picked_up(slug_data: SlugData)

@export var slug_data: SlugData
@export var base_hover_height: float = 0.14
@export var bob_amplitude: float = 0.08
@export var bob_speed: float = 2.6
@export var spin_speed_deg: float = 45.0
@export var visual_scale: float = 1.0
@export var show_label: bool = true
@export var require_interact: bool = false

@onready var visual_pivot: Node3D = $VisualPivot
@onready var ground_ring: MeshInstance3D = $GroundRing
@onready var glow_light: OmniLight3D = $GlowLight
@onready var label_3d: Label3D = $Label3D

var _elapsed: float = 0.0
var _collected: bool = false
var _player_in_range: Node = null


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_setup_visuals()


func _process(delta: float) -> void:
	if _collected:
		return

	_elapsed += delta
	visual_pivot.position.y = base_hover_height + sin(_elapsed * bob_speed) * bob_amplitude
	visual_pivot.rotate_y(deg_to_rad(spin_speed_deg) * delta)

	if require_interact and _player_in_range != null and Input.is_physical_key_pressed(KEY_E):
		_collect(_player_in_range)


func _setup_visuals() -> void:
	visual_pivot.position.y = base_hover_height
	visual_pivot.scale = Vector3.ONE * visual_scale

	if slug_data == null:
		label_3d.visible = false
		return

	if slug_data.model_scene != null:
		var instance := slug_data.model_scene.instantiate()
		visual_pivot.add_child(instance)

	glow_light.light_color = slug_data.accent_color
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(
		slug_data.accent_color.r,
		slug_data.accent_color.g,
		slug_data.accent_color.b,
		0.7
	)
	ring_mat.emission_enabled = true
	ring_mat.emission = slug_data.accent_color
	ring_mat.emission_energy_multiplier = 2.0
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ground_ring.material_override = ring_mat

	_refresh_label()


func _refresh_label() -> void:
	if slug_data == null or not show_label:
		label_3d.visible = false
		return
	label_3d.visible = true
	if require_interact and _player_in_range != null:
		label_3d.text = "[E] Raccogli %s" % slug_data.slug_name
	else:
		label_3d.text = slug_data.slug_name


func _on_body_entered(body: Node3D) -> void:
	if _collected or not body.has_method("collect_slug"):
		return
	_player_in_range = body
	if require_interact:
		_refresh_label()
	else:
		_collect(body)


func _on_body_exited(body: Node3D) -> void:
	if body == _player_in_range:
		_player_in_range = null
		_refresh_label()


func _collect(player: Node) -> void:
	if _collected:
		return
	_collected = true
	set_deferred("monitoring", false)
	label_3d.visible = false

	if slug_data != null and player.has_method("collect_slug"):
		player.collect_slug(slug_data)
		picked_up.emit(slug_data)

	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(visual_pivot, "position:y", base_hover_height + 0.65, 0.28).set_ease(Tween.EASE_OUT)
	tween.tween_property(visual_pivot, "scale", Vector3.ZERO, 0.28).set_ease(Tween.EASE_IN)
	tween.tween_property(ground_ring, "scale", Vector3.ZERO, 0.25).set_ease(Tween.EASE_IN)
	tween.tween_property(glow_light, "light_energy", 0.0, 0.25)
	tween.chain().tween_callback(queue_free)
