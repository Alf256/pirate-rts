class_name ModelNode
extends Node3D
## Modèle posé dans une scène, avec les matières communes à tous les modèles.

@export var model: PackedScene


func _ready() -> void:
	add_child(FactionModels.create(model))
