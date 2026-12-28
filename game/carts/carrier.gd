@abstract
class_name Carrier
extends Node3D
## Ce qui transporte les ressources d'un port sur ses routes : une charrette (`CartNode`) ou, chez les
## Indigènes, un ouistiti (`MarmosetCarrier`).


## Au-delà, il est apparu ailleurs : on ne le voit pas y courir.
const JUMP: float = 14.0


static func create(faction: int) -> Carrier:
	return MarmosetCarrier.new() if faction == Faction.ISLANDER else CartNode.new()


## `ground` donne la hauteur du sol que l'on voit en un point de la carte, route comprise.
@abstract func setup(ground: Callable) -> void


@abstract func set_faction(faction: int) -> void


## Va vers `place`. `goods` : une valeur de `Goods`. Rentré, il ne se voit plus.
@abstract func show_state(place: Vector3, goods: int, is_home: bool) -> void


## Ce qu'il porte, ou NONE.
@abstract func carried() -> int


## Ce qui se touche du pointeur.
@abstract func bodies() -> Array[Node3D]
