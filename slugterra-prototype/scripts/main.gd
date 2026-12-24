extends Node3D

## Luce e ambiente vanno impostati nella scena stessa: il sole e l'ambiente di
## anteprima dell'editor non esistono a runtime.


func _ready() -> void:
	$DirectionalLight3D.rotation_degrees = Vector3(-50, -30, 0)
