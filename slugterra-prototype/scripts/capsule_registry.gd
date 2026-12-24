class_name CapsuleRegistry
extends RefCounted

## Registro centrale delle capsule per elemento.
## Mappa il nome dell'elemento di uno SlugData al modello .glb corrispondente
## e centralizza la calibrazione dei materiali emissivi dei vetri (evita che
## la tonemap sovraesponga Fuoco, Fulmine, Ghiaccio o Energia).

const CAPSULE_PATHS := {
	"fuoco": "res://assets/capsules/OrangeFlameCapsule.glb",
	"acqua": "res://assets/capsules/WaterCapsule.glb",
	"vento": "res://assets/capsules/WindCapsule.glb",
	"terra": "res://assets/capsules/TerraCapsule.glb",
	"erba": "res://assets/capsules/ErbaCapsule.glb",
	"fulmine": "res://assets/capsules/FulmineCapsule.glb",
	"ghiaccio": "res://assets/capsules/GhiaccioCapsule.glb",
	"energia": "res://assets/capsules/EnergiaCapsule.glb",
	"psico": "res://assets/capsules/PsicoCapsule.glb",
	"veleno": "res://assets/capsules/VelenoCapsule.glb",
}

const GLASS_OVERRIDES := {
	"OrangeGlass": {"color": Color(1.0, 0.25, 0.02), "energy": 0.95},
	"Fulmine_Glass": {"color": Color(1.0, 0.88, 0.05), "energy": 0.85},
	"Ghiaccio_Glass": {"color": Color(0.45, 0.82, 1.0), "energy": 0.78},
	"Energia_Glass": {"color": Color(0.85, 0.92, 1.0), "energy": 0.75},
}


static func normalize_element(element: String) -> String:
	return element.strip_edges().to_lower()


static func has_element(element: String) -> bool:
	return CAPSULE_PATHS.has(normalize_element(element))


static func get_capsule_scene(element: String) -> PackedScene:
	var key := normalize_element(element)
	if not CAPSULE_PATHS.has(key):
		return null
	return load(CAPSULE_PATHS[key]) as PackedScene


static func tune_capsule_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for surface_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(surface_idx)
				if mat is StandardMaterial3D:
					var std := mat as StandardMaterial3D
					if GLASS_OVERRIDES.has(std.resource_name):
						var cfg: Dictionary = GLASS_OVERRIDES[std.resource_name]
						var dup := std.duplicate() as StandardMaterial3D
						dup.emission_enabled = true
						dup.emission = cfg["color"]
						dup.emission_energy_multiplier = cfg["energy"]
						mi.set_surface_override_material(surface_idx, dup)
	for child in node.get_children():
		tune_capsule_materials(child)
