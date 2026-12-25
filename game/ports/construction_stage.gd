class_name ConstructionStage
extends RefCounted
## Les quatre stades visibles d'un chantier. Bâtiment : fondations, charpente, murs,
## toit. Navire : quille, membrures, coque, mâts et voiles.

const COUNT: int = 4


## `progress` : part du travail déjà faite, de 0 à 1.
static func of(progress: float) -> int:
	return clampi(floori(progress * COUNT) + 1, 1, COUNT)


## Montre les couches de ce stade : `stage_2_4` se voit du deuxième au quatrième.
static func show_layers(model: Node3D, stage: int) -> void:
	for layer: Node3D in model.find_children("stage_*", "Node3D", true, false):
		var stages: PackedStringArray = layer.name.split("_")
		layer.visible = stages[1].to_int() <= stage and stage <= stages[2].to_int()
