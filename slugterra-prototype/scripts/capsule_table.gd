extends StaticBody3D

## Valorizza l'aspetto delle capsule in esposizione sul tavolo (senza toccare
## quelle sulla cintura del protagonista):
## - Vetro: shader con profondità cilindrica, gradiente interno, bordo Fresnel
##   e riflessi verticali da studio (sostituisce il nero opaco metallic=1/roughness=1
##   importato dal .glb).
## - Motivi (*_Pattern): rimuove la forte emissione grigio-bianca che appiattiva
##   i colori e abilita clearcoat lucido con shading 3D pieno.
## - Metalli (*_Metal / DarkMetal): rifinitura spazzolata più leggibile anche
##   senza un HDRI/skybox di riflessione nella scena.

const GLASS_SHADER_CODE := """
shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, specular_schlick_ggx;

uniform vec3 base_color : source_color = vec3(0.2, 0.2, 0.2);
uniform vec3 glow_color : source_color = vec3(1.0, 0.4, 0.05);
uniform vec3 rim_color : source_color = vec3(1.0, 0.7, 0.4);
uniform float glow_strength : hint_range(0.0, 2.0) = 0.65;
uniform float glass_roughness : hint_range(0.02, 1.0) = 0.06;
uniform float studio_sheen : hint_range(0.0, 2.0) = 0.72;

varying float v_local_x;
varying vec3 v_smooth_normal_view;

void vertex() {
	// Nel mesh Cylinder del .glb l'asse lungo e' local Y (-1.38 .. +1.38)
	// e la sezione circolare e' sul piano XZ (il nodo Glass e' poi ruotato di -90° su Z).
	v_local_x = clamp((VERTEX.y + 1.38) / 2.76, 0.0, 1.0);
	// Normale cilindrica liscia calcolata matematicamente per eliminare
	// lo shading sfaccettato (flat) del cilindro esportato da Blender.
	vec3 radial = vec3(VERTEX.x, 0.0, VERTEX.z);
	vec3 smooth_local = length(radial) > 0.0001 ? normalize(radial) : NORMAL;
	v_smooth_normal_view = normalize(MODELVIEW_NORMAL_MATRIX * smooth_local);
}

void fragment() {
	vec3 n = normalize(v_smooth_normal_view);
	vec3 v = normalize(VIEW);
	NORMAL = n;
	float ndv = clamp(abs(dot(n, v)), 0.0, 1.0);

	// Profondita' vetrosa: centro luminoso, lati piu' densi e saturi, bordo Fresnel.
	float fresnel = pow(1.0 - ndv, 2.8);
	float core = pow(ndv, 1.05);
	float vertical_grad = mix(0.62, 1.10, smoothstep(0.0, 0.9, v_local_x));

	// Riflessi verticali morbidi (stile softbox di Blender) lisci grazie alla normale analitica.
	vec3 key_dir = normalize(vec3(-0.55, 0.25, 0.80));
	vec3 fill_dir = normalize(vec3(0.70, 0.14, 0.70));
	float key_spec = pow(max(dot(reflect(-v, n), key_dir), 0.0), 48.0);
	float key_ribbon = pow(max(dot(reflect(-v, n), key_dir), 0.0), 10.0) * 0.26;
	float fill_spec = pow(max(dot(reflect(-v, n), fill_dir), 0.0), 28.0) * 0.42;

	ALBEDO = mix(base_color * 0.70, glow_color * 0.62, core) * vertical_grad;
	METALLIC = 0.06;
	ROUGHNESS = glass_roughness;
	SPECULAR = 0.92;

	vec3 internal_glow = glow_color * (0.22 + 0.78 * core) * vertical_grad * glow_strength;
	vec3 fresnel_glow = rim_color * fresnel * 0.44;
	vec3 studio_highlight = vec3(1.0, 0.98, 0.95) * (key_spec * 1.25 + key_ribbon + fill_spec) * studio_sheen;
	EMISSION = internal_glow + fresnel_glow + studio_highlight;
}
"""

const DISPLAY_CONFIG := {
	"Fuoco": {
		"base": Color(0.36, 0.04, 0.0),
		"glow": Color(1.0, 0.23, 0.02),
		"rim": Color(1.0, 0.56, 0.20),
		"strength": 0.72,
		"metal": Color(0.24, 0.21, 0.22),
	},
	"Acqua": {
		"base": Color(0.0, 0.08, 0.40),
		"glow": Color(0.02, 0.46, 0.96),
		"rim": Color(0.38, 0.82, 1.0),
		"strength": 0.72,
		"metal": Color(0.22, 0.28, 0.34),
	},
	"Vento": {
		"base": Color(0.20, 0.24, 0.30),
		"glow": Color(0.64, 0.70, 0.78),
		"rim": Color(0.92, 0.95, 1.0),
		"strength": 0.50,
		"metal": Color(0.50, 0.53, 0.58),
	},
	"Terra": {
		"base": Color(0.20, 0.11, 0.04),
		"glow": Color(0.66, 0.40, 0.16),
		"rim": Color(0.90, 0.68, 0.38),
		"strength": 0.62,
		"metal": Color(0.30, 0.24, 0.19),
	},
	"Erba": {
		"base": Color(0.03, 0.22, 0.05),
		"glow": Color(0.18, 0.72, 0.22),
		"rim": Color(0.55, 0.96, 0.50),
		"strength": 0.64,
		"metal": Color(0.20, 0.27, 0.20),
	},
	"Fulmine": {
		"base": Color(0.34, 0.24, 0.0),
		"glow": Color(1.0, 0.82, 0.04),
		"rim": Color(1.0, 0.95, 0.42),
		"strength": 0.56,
		"metal": Color(0.34, 0.30, 0.20),
	},
	"Ghiaccio": {
		"base": Color(0.05, 0.24, 0.42),
		"glow": Color(0.28, 0.74, 0.98),
		"rim": Color(0.76, 0.95, 1.0),
		"strength": 0.56,
		"metal": Color(0.62, 0.72, 0.78),
	},
	"Energia": {
		"base": Color(0.16, 0.24, 0.42),
		"glow": Color(0.62, 0.78, 1.0),
		"rim": Color(0.94, 0.97, 1.0),
		"strength": 0.50,
		"metal": Color(0.68, 0.70, 0.74),
	},
	"Psico": {
		"base": Color(0.32, 0.03, 0.20),
		"glow": Color(1.0, 0.24, 0.64),
		"rim": Color(1.0, 0.66, 0.88),
		"strength": 0.66,
		"metal": Color(0.38, 0.23, 0.32),
	},
	"Veleno": {
		"base": Color(0.15, 0.01, 0.22),
		"glow": Color(0.54, 0.05, 0.76),
		"rim": Color(0.84, 0.36, 1.0),
		"strength": 0.72,
		"metal": Color(0.26, 0.19, 0.28),
	},
}

var _glass_shader: Shader


func _ready() -> void:
	_glass_shader = Shader.new()
	_glass_shader.code = GLASS_SHADER_CODE
	_enhance_display_capsules($Capsules)


func _enhance_display_capsules(capsules_root: Node) -> void:
	for capsule in capsules_root.get_children():
		var cfg: Dictionary = DISPLAY_CONFIG.get(capsule.name, {})
		if cfg.is_empty():
			CapsuleRegistry.tune_capsule_materials(capsule)
			continue
		_apply_display_style(capsule, cfg)


func _apply_display_style(node: Node, cfg: Dictionary) -> void:
	if node is MeshInstance3D:
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			for surface_idx in range(mi.mesh.get_surface_count()):
				var mat := mi.mesh.surface_get_material(surface_idx)
				if mat is StandardMaterial3D:
					var std := mat as StandardMaterial3D
					var mname := std.resource_name
					if mname.contains("Glass"):
						var sm := ShaderMaterial.new()
						sm.shader = _glass_shader
						sm.set_shader_parameter("base_color", cfg["base"])
						sm.set_shader_parameter("glow_color", cfg["glow"])
						sm.set_shader_parameter("rim_color", cfg["rim"])
						sm.set_shader_parameter("glow_strength", cfg["strength"])
						mi.set_surface_override_material(surface_idx, sm)
					elif mname.contains("Pattern") or mname == "FlameMat":
						var pat := std.duplicate() as StandardMaterial3D
						pat.vertex_color_use_as_albedo = true
						pat.albedo_color = Color(0.96, 0.96, 0.98, 1.0)
						pat.metallic = 0.08
						pat.roughness = 0.22
						pat.clearcoat_enabled = true
						pat.clearcoat = 0.65
						pat.clearcoat_roughness = 0.14
						# Sostituisce il grigio piatto del .glb con una lieve tinta dell'elemento.
						pat.emission_enabled = true
						pat.emission = cfg["rim"]
						pat.emission_energy_multiplier = 0.04
						mi.set_surface_override_material(surface_idx, pat)
					elif mname.contains("Metal"):
						var met := std.duplicate() as StandardMaterial3D
						met.albedo_color = cfg["metal"]
						met.metallic = 0.60
						met.roughness = 0.26
						met.clearcoat_enabled = true
						met.clearcoat = 0.35
						met.clearcoat_roughness = 0.20
						mi.set_surface_override_material(surface_idx, met)
	for child in node.get_children():
		_apply_display_style(child, cfg)
