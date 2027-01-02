class_name LabourHand
extends RefCounted
## Un ouvrier qui vit sur place : il choisit sa tâche et règle ses gestes image par image. Au
## champ, c'est un `FieldHand` ; au camp de trappeurs, un `Trapper`.


func advance(_delta: float) -> void:
	pass


## Son propre chemin jusqu'à la porte, le soir. `way` : celui de l'équipe, s'il n'en trouve pas.
func way_home(way: Array[Vector3]) -> Array[Vector3]:
	return way
