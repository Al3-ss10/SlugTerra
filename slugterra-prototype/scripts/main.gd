extends Node3D

## Luce e ambiente vanno impostati nella scena stessa: il sole e l'ambiente di
## anteprima dell'editor non esistono a runtime.

@onready var player: CharacterBody3D = $Player
@onready var slug_counter_label: Label = $HUD/CounterPanel/Margin/SlugCounterLabel
@onready var toast_label: Label = $HUD/ToastLabel

var _toast_tween: Tween


func _ready() -> void:
	$DirectionalLight3D.rotation_degrees = Vector3(-50, -30, 0)
	if player.has_signal("slug_collected"):
		player.slug_collected.connect(_on_slug_collected)
	_update_counter()


func _on_slug_collected(slug_data: SlugData) -> void:
	_update_counter()
	_show_toast("Hai raccolto %s! (%s)" % [slug_data.slug_name, slug_data.element])


func _update_counter() -> void:
	var count: int = player.collected_slugs.size()
	if count == 0:
		slug_counter_label.text = "Slug raccolti: 0"
		return
	var names: PackedStringArray = []
	for s in player.collected_slugs:
		names.append(s.slug_name)
	slug_counter_label.text = "Slug raccolti: %d — %s" % [count, ", ".join(names)]


func _show_toast(message: String) -> void:
	if _toast_tween != null and _toast_tween.is_valid():
		_toast_tween.kill()
	toast_label.text = message
	toast_label.modulate.a = 1.0
	toast_label.visible = true
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.2)
	_toast_tween.tween_property(toast_label, "modulate:a", 0.0, 0.8)
	_toast_tween.tween_callback(func() -> void: toast_label.visible = false)
