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
## Bâtiment à construire, une valeur de `Building`, sa place et secondes de travail
## restantes.
var building: int = Building.NONE
var building_place: Vector2
## Crans dont le joueur a tourné le bâtiment à construire.
var building_turn: int = 0
var building_time_left: float = 0.0
## Vrai pour améliorer ce que `building_place` désigne : un bâtiment, ou le port.
var is_upgrading: bool = false
## Vrai pour réparer le bâtiment posé à `building_place`.
var is_repairing: bool = false
## Vrai pour bâtir le feu de leur port, à `building_place`.
var is_lighting: bool = false
## Vrai pour bâtir l'exploitation du gisement de `opening_goods`.
var is_opening: bool = false
var opening_goods: int = Goods.NONE
## Encore à l'aller : rien n'est récolté, un nouvel ordre est suivi aussitôt.
var is_outbound: bool = false
## Arbres à abattre pendant ce trajet, dans l'ordre.
var trees: PackedInt32Array = []
## Au travail sur place, tournés vers `work_place`. Visible par tous.
var is_working: bool = false
var work_place: Vector2
## Ressource qu'ils sont en train de récolter, ou NONE s'ils bâtissent. Visible par
## tous, comme leur geste.
var work_goods: int = Goods.NONE
## Colons encore debout. Visible par tous.
var count: int = 4

## Secondes à passer à l'abri dans leur port, après une attaque. Au-dessus de 0, ils
## y courent ou s'y cachent. Tous voient qu'ils fuient, pas pour combien de temps.
var shelter_time: float = 0.0

# Reste chez l'hôte :
## Part du prochain colon à tomber.
var wounds: float = 0.0
## Là où le joueur veut abattre des arbres, d'abord autour du port.
var aim: Vector2
## Le joueur vient de désigner un arbre : ils partent quoi qu'il arrive.
var is_sent: bool = false
## Trajet en cours : départ, arrêts, ouvrage de chaque arrêt, et durées en secondes.
var _from: Vector2
var _stops: PackedVector2Array = []
var _works: PackedVector2Array = []
var _walk_out: float = 0.0
var _stay: float = 0.0
var _walk_back: float = 0.0


func is_travelling() -> bool:
	return trip_goods != Goods.NONE


func is_fleeing() -> bool:
	return shelter_time > 0.0


## Loin de leur chantier : en trajet, ou en fuite.
func is_away() -> bool:
	return is_travelling() or is_fleeing()


## Occupés à bâtir, à améliorer ou à réparer : ils ne récoltent pas.
func is_building() -> bool:
	return building != Building.NONE or is_upgrading or is_repairing or is_lighting or is_opening


## Vrai s'ils améliorent, réparent ou éclairent ce qui se trouve à cette place.
func is_working_on(place: Vector2) -> bool:
	return (is_upgrading or is_repairing or is_lighting) and building_place.is_equal_approx(place)


## Fin d'une amélioration ou d'une réparation, réussie ou non.
func stop_working() -> void:
	is_upgrading = false
	is_repairing = false
	is_lighting = false
	building_time_left = 0.0
	is_working = false


func change_goods(wanted: int) -> void:
	if goods != wanted:
		goods = wanted
		turn_back()


## Abandonne un trajet où rien n'est encore récolté.
func turn_back() -> void:
	if is_outbound:
		end_trip()


## Part de là où ils sont, travaille en tout `stay` secondes à ces ouvrages, à
## `arm_length` de chacun, puis rentre.
func start_trip(
	works: PackedVector2Array, arm_length: float, home: Vector2, speed: float, stay: float
) -> void:
	trip_goods = goods
	_from = position
	_works = works
	_stops.clear()
	for work: Vector2 in works:
		_stops.append(work.move_toward(home, arm_length))
	_walk_out = position.distance_to(_stops[0]) / speed
	_walk_back = home.distance_to(_stops[-1]) / speed
	_stay = maxf(stay, 0.0)
	time_left = _walk_out + _stay + _walk_back
	is_outbound = true


## Met à jour la position et ce qu'ils portent, selon le temps restant.
func follow_trip(home: Vector2) -> void:
	is_working = false
	is_outbound = time_left > _stay + _walk_back
	if is_outbound:
		var walked: float = _walk_out + _stay + _walk_back - time_left
		position = _from.lerp(_stops[0], walked / _walk_out)
	elif time_left > _walk_back:
		var stop: int = mini(stops_done(), _stops.size() - 1)
		position = _stops[stop]
		work_place = _works[stop]
		is_working = true
		work_goods = trip_goods
	else:
		carried = trip_goods
		position = home if _walk_back == 0.0 else home.lerp(_stops[-1], time_left / _walk_back)


## Arrêts où le travail est fini.
func stops_done() -> int:
	if is_outbound:
		return 0
	if time_left <= _walk_back or _stay == 0.0:
		return _stops.size()
	return floori((_stay + _walk_back - time_left) / _stay * _stops.size() + 0.0001)


func end_trip() -> void:
	trip_goods = Goods.NONE
	carried = Goods.NONE
	time_left = 0.0
	trees.clear()
	is_outbound = false
	is_working = false


## Renvoie vrai une fois arrivés.
func walk_to(place: Vector2, distance: float) -> bool:
	position = position.move_toward(place, distance)
	is_working = false
	return position == place


func gain_experience(balance: Balance) -> void:
	experience += 1
	level = Balance.level_for(experience, balance.settlers_level_experience)


## Un adversaire voit les colons et ce qu'ils portent, pas leurs consignes.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "port_id": port_id,
		"position": position, "carried": carried,
		"is_working": is_working, "work_place": work_place,
		"work_goods": work_goods if is_working else Goods.NONE,
		"count": count, "shelter_time": shelter_time if for_owner else signf(shelter_time),
	}
	if for_owner:
		data["experience"] = experience
		data["level"] = level
		data["goods"] = goods
		data["trip_goods"] = trip_goods
		data["time_left"] = time_left
		data["building"] = building
		data["building_place"] = building_place
		data["building_turn"] = building_turn
		data["building_time_left"] = building_time_left
		data["is_upgrading"] = is_upgrading
		data["is_repairing"] = is_repairing
		data["is_lighting"] = is_lighting
		data["is_opening"] = is_opening
		data["opening_goods"] = opening_goods
		data["trees"] = trees
		data["is_outbound"] = is_outbound
	return data


static func from_dict(data: Dictionary) -> Settlers:
	var settlers := Settlers.new()
	settlers.id = data["id"]
	settlers.owner_id = data["owner_id"]
	settlers.port_id = data["port_id"]
	settlers.position = data["position"]
	settlers.carried = data["carried"]
	settlers.is_working = data["is_working"]
	settlers.work_place = data["work_place"]
	settlers.work_goods = data["work_goods"]
	settlers.count = data["count"]
	settlers.shelter_time = data["shelter_time"]
	settlers.experience = data.get("experience", 0)
	settlers.level = data.get("level", 1)
	settlers.goods = data.get("goods", Goods.NONE)
	settlers.trip_goods = data.get("trip_goods", Goods.NONE)
	settlers.time_left = data.get("time_left", 0.0)
	settlers.building = data.get("building", Building.NONE)
	settlers.building_time_left = data.get("building_time_left", 0.0)
	settlers.is_upgrading = data.get("is_upgrading", false)
	settlers.is_repairing = data.get("is_repairing", false)
	settlers.is_lighting = data.get("is_lighting", false)
	settlers.is_opening = data.get("is_opening", false)
	settlers.opening_goods = data.get("opening_goods", Goods.NONE)
	settlers.is_outbound = data.get("is_outbound", false)
	settlers.building_place = data.get("building_place", Vector2.ZERO)
	settlers.building_turn = data.get("building_turn", 0)
	settlers.trees = data.get("trees", PackedInt32Array())
	return settlers
