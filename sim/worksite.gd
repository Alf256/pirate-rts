class_name Worksite
extends RefCounted
## Travaux d'un port : un bâtiment, une exploitation, une amélioration ou une
## réparation. Des charrettes y portent une à une les ressources du prix, déjà payées,
## et l'ouvrage avance avec ce qui est arrivé. `WorksiteSystem` le fait vivre.

enum Kind { BUILDING, EXPLOITATION, UPGRADE, REPAIR, EXTENSION }

## Absorbe les arrondis du temps de travail.
const MARGIN: float = 0.001

var id: int
var owner_id: int
var port_id: int
var kind: Kind
## Place du bâtiment, du gisement, de la maison ou de l'extension d'une exploitation, ou celle du
## port.
var place: Vector2
## Bâtiment à construire, et crans dont le joueur l'a tourné. Pour une exploitation, les quarts
## de tour de sa maison.
var building: int = Building.NONE
var turn: int = 0
## Exploitation à bâtir, à améliorer ou à étendre, ou NONE.
var goods: int = Goods.NONE
## Ce que ces travaux ajoutent à l'exploitation, valeur de `FarmExtension`.
var extension: int = FarmExtension.NONE
## Où se dresse cette extension, ou null.
var spot: ExtensionSpot
## Secondes de travail en tout, et déjà faites. Visibles par ceux qui voient le chantier.
var work_time: float = 0.0
var work_done: float = 0.0
## Vrai tant que des ouvriers y travaillent : faux si une livraison manque.
var is_working: bool = false
## Ce que les charrettes doivent apporter, et ce qui est arrivé. Seul le propriétaire les
## connaît.
var price: Dictionary[int, int] = {}
var brought: Dictionary[int, int] = {}
## Allure du travail, chez les Indigènes selon leurs ouistitis libres. 0 : personne n'y
## travaille. Seul le propriétaire la connaît.
var pace: float = 1.0
## Ce que le port doit encore payer d'un chantier lancé à crédit : voir `Credit`. Connu du
## propriétaire seul.
var owed: Dictionary[int, int] = {}

# Reste chez l'hôte :
## Bout de la route qui y mène.
var road_end: Vector2
## Travail déjà compté dans la solidité du bâtiment réparé.
var repaired: float = 0.0


static func create(p_kind: Kind, p_place: Vector2, p_work_time: float) -> Worksite:
	var site := Worksite.new()
	site.kind = p_kind
	site.place = p_place
	site.road_end = p_place
	site.work_time = p_work_time
	return site


## Vrai si rien ne s'y dressait : une route s'y trace.
func is_new_place() -> bool:
	return kind == Kind.BUILDING or kind == Kind.EXPLOITATION


## Part de l'ouvrage déjà faite, de 0 à 1.
func progress() -> float:
	return work_done / work_time if work_time > 0.0 else 1.0


func time_left() -> float:
	return work_time - work_done


## Ce qui n'est pas encore arrivé.
func awaited() -> Dictionary[int, int]:
	var left: Dictionary[int, int] = {}
	for wanted: int in price:
		var count: int = price[wanted] - brought.get(wanted, 0)
		if count > 0:
			left[wanted] = count
	return left


## Ce que les charrettes peuvent encore apporter : le reste n'est pas payé.
func deliverable() -> Dictionary[int, int]:
	var left: Dictionary[int, int] = awaited()
	for goods_owed: int in owed:
		left[goods_owed] -= owed[goods_owed]
		if left[goods_owed] == 0:
			left.erase(goods_owed)
	return left


func bring(delivered: int) -> void:
	brought[delivered] = brought.get(delivered, 0) + 1


## Les ouvriers vont aussi loin que les livraisons le permettent.
func work(delta: float) -> void:
	var before: float = work_done
	work_done = minf(work_done + delta * pace, _reachable())
	is_working = work_done > before


## Vrai si des ouvriers y auraient de quoi faire.
func has_work() -> bool:
	return work_done < _reachable()


func _reachable() -> float:
	var total: int = Cost.units(price)
	return work_time * (Cost.units(brought) / float(total) if total > 0 else 1.0)


func is_done() -> bool:
	return time_left() <= MARGIN and awaited().is_empty()


## Un adversaire voit l'ouvrage monter, pas ce qu'il attend.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "port_id": port_id, "kind": kind, "place": place,
		"building": building, "turn": turn, "goods": goods, "extension": extension,
		"work_time": work_time,
		"work_done": work_done, "is_working": is_working,
	}
	if spot != null:
		data["spot"] = spot.to_dict()
	if for_owner:
		data["price"] = price.duplicate()
		data["brought"] = brought.duplicate()
		data["pace"] = pace
		data["owed"] = owed.duplicate()
	return data


static func from_dict(data: Dictionary) -> Worksite:
	var site := Worksite.new()
	site.id = data["id"]
	site.owner_id = data["owner_id"]
	site.port_id = data["port_id"]
	site.kind = data["kind"]
	site.place = data["place"]
	site.building = data["building"]
	site.turn = data["turn"]
	site.goods = data["goods"]
	site.extension = data["extension"]
	if data.has("spot"):
		site.spot = ExtensionSpot.from_dict(data["spot"] as Dictionary)
	site.work_time = data["work_time"]
	site.work_done = data["work_done"]
	site.is_working = data["is_working"]
	site.price.assign(data.get("price", {}) as Dictionary)
	site.brought.assign(data.get("brought", {}) as Dictionary)
	site.pace = data.get("pace", 1.0)
	site.owed.assign(data.get("owed", {}) as Dictionary)
	return site
