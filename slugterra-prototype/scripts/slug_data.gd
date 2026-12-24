class_name SlugData
extends Resource

## Scheda dati generica per uno slug (equivalente di un Data Asset).
## Permette di aggiungere nuovi slug come file .tres senza creare uno script
## dedicato per ciascuno.

@export var id: StringName = &""
@export var slug_name: String = ""
@export_enum("Principale", "Spin-off", "Fan made", "Originale") var origin: String = "Principale"
@export_enum("Comune", "Non comune", "Rara", "Leggendaria") var rarity: String = "Comune"
@export var element: String = ""
@export_multiline var base_ability: String = ""
@export_multiline var ghoul_ability: String = ""
@export var habitat: String = ""
@export var wild_behavior: String = ""
@export var accent_color: Color = Color(0.2, 0.7, 1.0, 1.0)
@export var model_scene: PackedScene
