class_name SlugBelt
extends Node3D

## Gestisce le capsule visibili sulla cintura del protagonista.
## Quando uno slug di un determinato elemento viene raccolto per la prima volta,
## una capsula di quel tipo compare nel primo slot libero della cintura.
##
## Il nodo va posizionato dentro CharacterModel in modo che segua bob, sway,
## respirazione e inclinazione del personaggio.

## Angoli in gradi attorno all'asse Y in spazio locale di CharacterModel:
## 0° = centro schiena (+Z, rivolto verso la camera in terza persona).
## Le fasce ±90° (braccia) vengono evitate su entrambi i lati.
const SLOT_ANGLES_DEG: Array[float] = [
	0.0, 26.0, -26.0, 52.0, -52.0, 128.0, -128.0, 154.0, -154.0, 180.0
]

@export var belt_radius: float = 0.145
@export var belt_center_y: float = 1.07
@export var belt_center_z: float = 0.0
@export var capsule_offset_y: float = -0.028
@export var capsule_scale: float = 0.032

## Mappa elemento normalizzato -> Node3D slot creato sulla cintura
var _slots_by_element: Dictionary = {}
var _clip_mesh: BoxMesh
var _clip_material: StandardMaterial3D


func _ready() -> void:
	_clip_mesh = BoxMesh.new()
	_clip_mesh.size = Vector3(0.024, 0.042, 0.026)
	_clip_material = StandardMaterial3D.new()
	_clip_material.albedo_color = Color(0.14, 0.14, 0.16, 1.0)
	_clip_material.metallic = 0.75
	_clip_material.roughness = 0.35


func add_capsule(element: String) -> bool:
	var key := CapsuleRegistry.normalize_element(element)
	if key.is_empty():
		return false

	# Tipo gia' presente sulla cintura: evidenzia con un lieve impulso senza duplicare.
	if _slots_by_element.has(key):
		var existing: Node3D = _slots_by_element[key]
		_pulse_slot(existing)
		return false

	var slot_index := _slots_by_element.size()
	if slot_index >= SLOT_ANGLES_DEG.size():
		push_warning("SlugBelt: nessuno slot libero per l'elemento '%s'." % element)
		return false

	var scene := CapsuleRegistry.get_capsule_scene(key)
	if scene == null:
		push_warning("SlugBelt: nessuna capsula registrata per l'elemento '%s'." % element)
		return false

	var angle_rad := deg_to_rad(SLOT_ANGLES_DEG[slot_index])
	var slot_y := belt_center_y + capsule_offset_y

	var slot_pivot := Node3D.new()
	slot_pivot.name = "Capsule_%s" % key.capitalize()
	slot_pivot.position = Vector3(
		sin(angle_rad) * belt_radius,
		slot_y,
		belt_center_z + cos(angle_rad) * belt_radius
	)
	slot_pivot.rotation.y = angle_rad
	add_child(slot_pivot)

	# Gancio metallico che collega la capsula al toro della cintura.
	var clip := MeshInstance3D.new()
	clip.name = "BeltClip"
	clip.mesh = _clip_mesh
	clip.material_override = _clip_material
	clip.position = Vector3(0.0, -capsule_offset_y, -0.0305)
	slot_pivot.add_child(clip)

	# Capsula verticale (CapL in basso, coerente con capsule_table.tscn).
	var capsule_instance := scene.instantiate() as Node3D
	capsule_instance.name = "Model"
	capsule_instance.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	capsule_instance.scale = Vector3.ZERO
	CapsuleRegistry.tune_capsule_materials(capsule_instance)
	slot_pivot.add_child(capsule_instance)

	_slots_by_element[key] = slot_pivot

	var tween := create_tween()
	tween.tween_property(
		capsule_instance, "scale", Vector3.ONE * capsule_scale, 0.32
	).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return true


func has_capsule_element(element: String) -> bool:
	return _slots_by_element.has(CapsuleRegistry.normalize_element(element))


func get_capsule_count() -> int:
	return _slots_by_element.size()


func _pulse_slot(slot_pivot: Node3D) -> void:
	var model := slot_pivot.get_node_or_null("Model") as Node3D
	if model == null:
		return
	var base := Vector3.ONE * capsule_scale
	var tween := create_tween()
	tween.tween_property(model, "scale", base * 1.18, 0.12).set_ease(Tween.EASE_OUT)
	tween.tween_property(model, "scale", base, 0.18).set_ease(Tween.EASE_IN_OUT)
