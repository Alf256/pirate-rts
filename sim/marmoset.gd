class_name Marmoset
extends RefCounted
## Un ouistiti envoyé voler dans un port ennemi, loin de son dresseur. Ceux qui sont restés avec
## lui se comptent dans `Soldiers.marmosets`. `MarmosetSystem` le fait courir.

var id: int
var owner_id: int
## Visible par tous ceux qui voient cette place.
var position: Vector2
var is_grabbing: bool = false
## Cargaison qu'il porte, ou `Goods.NONE`. Les autres voient qu'il est chargé, pas de quoi.
var goods: int = Goods.NONE
var is_loaded: bool = false
## Connu du propriétaire seul : l'unité de son dresseur.
var trainer_id: int = 0

# Reste chez l'hôte :
## Port qu'il vole, et place où il fouille.
var port_id: int = 0
var is_returning: bool = false
## Un tir l'a fait fuir : plus rien ne le vise jusqu'à son retour.
var is_scared: bool = false
var grab_time_left: float = 0.0
var route: Array[Vector2] = []
## Là où mène cette route.
var destination: Vector2


func load_up(p_goods: int) -> void:
	goods = p_goods
	is_loaded = true


func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "position": position, "is_grabbing": is_grabbing,
		"is_loaded": is_loaded,
	}
	if for_owner:
		data["trainer_id"] = trainer_id
		data["goods"] = goods
	return data


static func from_dict(data: Dictionary) -> Marmoset:
	var marmoset := Marmoset.new()
	marmoset.id = data["id"]
	marmoset.owner_id = data["owner_id"]
	marmoset.position = data["position"]
	marmoset.is_grabbing = data["is_grabbing"]
	marmoset.is_loaded = data["is_loaded"]
	marmoset.trainer_id = data.get("trainer_id", 0)
	marmoset.goods = data.get("goods", Goods.NONE)
	return marmoset
