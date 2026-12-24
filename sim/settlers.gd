class_name Settlers
extends RefCounted
## Groupe de 4 colons, qui agit comme une seule unité. Rattaché pour toujours à
## un port, il y rapporte la ressource choisie par le joueur.

var id: int
var owner_id: int
var port_id: int
var position: Vector2
## Cargaisons rapportées, toutes ressources confondues, et niveau à partir de 1.
## Connus du propriétaire seul.
var experience: int = 0
var level: int = 1
## Ressource rapportée en ce moment, une valeur de `Goods`. Visible par tous.
var carried: int = Goods.NONE
## Ressource choisie, récoltée dès le prochain départ.
var goods: int = Goods.NONE
## Ressource du trajet en cours, ou NONE au port.
var trip_goods: int = Goods.NONE
## Secondes avant de rapporter cette ressource.
var time_left: float = 0.0
## Bâtiment à construire, une valeur de `Building`, et secondes de travail restantes.
var building: int = Building.NONE
var building_time_left: float = 0.0
## Secondes de travail restantes pour défricher un terrain, ou 0.
var clearing_time_left: float = 0.0
## Gisement du trajet en cours. Reste chez l'hôte.
var deposit_position: Vector2


func is_travelling() -> bool:
	return trip_goods != Goods.NONE


func is_building() -> bool:
	return building != Building.NONE


func is_clearing() -> bool:
	return clearing_time_left > 0.0


## Bâtit ou défriche : ne récolte pas et n'accepte pas d'autre travail.
func is_busy() -> bool:
	return is_building() or is_clearing()


func gain_experience(balance: Balance) -> void:
	experience += 1
	level = Balance.level_for(experience, balance.settlers_level_experience)


## Un adversaire voit les colons et ce qu'ils portent, pas leurs consignes.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "port_id": port_id,
		"position": position, "carried": carried,
	}
	if for_owner:
		data["experience"] = experience
		data["level"] = level
		data["goods"] = goods
		data["trip_goods"] = trip_goods
		data["time_left"] = time_left
		data["building"] = building
		data["building_time_left"] = building_time_left
		data["clearing_time_left"] = clearing_time_left
	return data


static func from_dict(data: Dictionary) -> Settlers:
	var settlers := Settlers.new()
	settlers.id = data["id"]
	settlers.owner_id = data["owner_id"]
	settlers.port_id = data["port_id"]
	settlers.position = data["position"]
	settlers.carried = data["carried"]
	settlers.experience = data.get("experience", 0)
	settlers.level = data.get("level", 1)
	settlers.goods = data.get("goods", Goods.NONE)
	settlers.trip_goods = data.get("trip_goods", Goods.NONE)
	settlers.time_left = data.get("time_left", 0.0)
	settlers.building = data.get("building", Building.NONE)
	settlers.building_time_left = data.get("building_time_left", 0.0)
	settlers.clearing_time_left = data.get("clearing_time_left", 0.0)
	return settlers
