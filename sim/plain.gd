class_name Plain
extends RefCounted
## Terrain plat, à l'intérieur d'une île. Des arbres y poussent tant que personne
## n'y bâtit.

var position: Vector2
var radius: float


static func create(p_position: Vector2, p_radius: float) -> Plain:
	var plain := Plain.new()
	plain.position = p_position
	plain.radius = p_radius
	return plain
