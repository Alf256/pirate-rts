class_name Port
extends RefCounted

var id: int
var owner_id: int
## Sur la côte : un navire s'arrête au large, à portée de chargement.
var position: Vector2
## Connue du propriétaire seul. Le niveau, à partir de 1, est visible par tous.
var experience: int = 0
var level: int = 1
## Ressources que ses colons peuvent récolter, dans l'ordre de `Goods`.
var harvestable: Array[int] = []
## Cargaisons en attente, par ressource.
var stockpile: Dictionary[int, int] = {}
## Bâtiments terminés, valeurs de `Building`. Visibles par tous.
var buildings: Array[int] = []
## Terrains défrichés, occupés ou non. Visibles par tous.
var cleared_plots: int = 0
## Secondes avant la fin du navire en construction, ou 0.
var build_time_left: float = 0.0
## Ce que chaque port a payé pour ce navire, à rendre s'il est annulé. Reste chez
## l'hôte.
var build_payment: Dictionary[int, Dictionary] = {}

## Recharge restante des canons, en secondes. Reste chez l'hôte.
var cannon_reload: float = 0.0


func stock_of(goods: int) -> int:
	return stockpile.get(goods, 0)


func add_goods(goods: int) -> void:
	stockpile[goods] = stock_of(goods) + 1


func take_goods(goods: int) -> void:
	assert(stock_of(goods) > 0)
	stockpile[goods] -= 1


## Ressources que ce port peut fournir, maintenant ou plus tard.
func offered_goods() -> Array[int]:
	return Goods.ALL.filter(
		func(goods: int) -> bool: return goods in harvestable or stock_of(goods) > 0
	)


func has_building(building: int) -> bool:
	return building in buildings


## Unités de colons que ce port peut loger : une par niveau et une par maison.
func max_settlers() -> int:
	return level + buildings.count(Building.HOUSE)


## Terrains défrichés où rien n'est bâti ni en chantier. `settlers` : ceux du port.
func free_plots(settlers: Array[Settlers]) -> int:
	var sites: int = 0
	for unit: Settlers in settlers:
		sites += int(unit.is_building())
	return cleared_plots - buildings.size() - sites


func has_land_to_clear(settlers: Array[Settlers], balance: Balance) -> bool:
	var plots: int = cleared_plots
	for unit: Settlers in settlers:
		plots += int(unit.is_clearing())
	return plots < balance.max_plots()


## Places pour chaque ressource.
func stockpile_limit(balance: Balance) -> int:
	var extra: int = balance.warehouse_stockpile if has_building(Building.WAREHOUSE) else 0
	return balance.stockpile_limit(level) + extra


func ship_build_time(balance: Balance) -> float:
	if has_building(Building.SHIPYARD):
		return balance.shipyard_build_time
	return balance.ship_build_time


func is_building() -> bool:
	return build_time_left > 0.0


func gain_experience(balance: Balance) -> void:
	experience += 1
	level = Balance.level_for(experience, balance.port_level_experience)


## Un adversaire voit le port, son niveau, ses terrains et ses bâtiments, pas son stock ni sa construction.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "position": position, "level": level,
		"buildings": PackedInt64Array(buildings), "cleared_plots": cleared_plots,
	}
	if for_owner:
		data["experience"] = experience
		data["harvestable"] = PackedInt64Array(harvestable)
		data["stockpile"] = stockpile.duplicate()
		data["build_time_left"] = build_time_left
	return data


static func from_dict(data: Dictionary) -> Port:
	var port := Port.new()
	port.id = data["id"]
	port.owner_id = data["owner_id"]
	port.position = data["position"]
	port.level = data["level"]
	port.buildings.assign(Array(data["buildings"] as PackedInt64Array))
	port.cleared_plots = data["cleared_plots"]
	port.experience = data.get("experience", 0)
	port.harvestable.assign(Array(data.get("harvestable", PackedInt64Array()) as PackedInt64Array))
	port.stockpile.assign(data.get("stockpile", {}) as Dictionary)
	port.build_time_left = data.get("build_time_left", 0.0)
	return port
