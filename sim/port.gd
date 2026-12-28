class_name Port
extends RefCounted

var id: int
var owner_id: int
## Nom de la colonie. Un adversaire ne le reçoit que s'il voit le port ; sinon, il est vide.
var port_name: String = ""
## Sur la côte : un navire s'arrête au large, à portée de chargement.
var position: Vector2
## À partir de 1. Il monte par une amélioration payée. Visible par tous.
var level: int = 1
## Ressources à portée de ses exploitations, dans l'ordre de `Goods`.
var harvestable: Array[int] = []
## Vrai si son gibier sert à dresser des ouistitis (`Troop`), et secondes avant que le
## prochain le soit, 0 si aucun dressage n'est en cours. Seul le propriétaire le sait.
var trains_marmosets: bool = false
var training_time_left: float = 0.0
## Parmi elles, celles dont l'exploitation est bâtie. Visibles par tous.
var opened: Array[int] = []
## Niveau de chacune, par ressource : absente, elle est au niveau 1. Visible par tous.
var opened_levels: Dictionary[int, int] = {}
## Quarts de tour donnés à la maison de chacune.
var opened_turns: Dictionary[int, int] = {}
## Niveau de la réserve de chacune, par ressource : absente, elle n'est pas bâtie. Visible par
## tous, comme celui du moulin et de la boulangerie du champ.
var reserve_levels: Dictionary[int, int] = {}
var mill_level: int = 0
var bakery_level: int = 0
## Ce que sa boulangerie a déjà épargné sur ses soldats, en centièmes de cargaison
## (`Barracks.soldiers_price`). Visible de son seul propriétaire.
var soldier_savings: int = 0
## De même pour l'indigoterie de sa carrière.
var indigo_level: int = 0
## Niveau des coureurs des bois de son camp de trappeurs, 0 sans eux. Visible par tous.
var runners_level: int = 0
## Cargaisons en attente, par ressource.
var stockpile: Dictionary[int, int] = {}
## Celui de son propriétaire, partagé par tous ses ports. Null chez un adversaire.
var happiness: Happiness
## Bâtiments terminés, valeurs de `Building`. Visibles par tous.
var buildings: Array[int] = []
## Place de chacun, dans le même ordre.
var building_places: PackedVector2Array = []
## Crans dont le joueur a tourné chaque bâtiment, dans le même ordre.
var building_turns: PackedInt32Array = []
## Niveau de chacun, à partir de 1, dans le même ordre.
var building_levels: PackedInt32Array = []
## Niveau de la réserve de chacun, dans le même ordre : 0 s'il n'en a pas.
var building_reserves: PackedInt32Array = []
## De même pour la scie à eau et la pépinière d'une scierie.
var building_saws: PackedInt32Array = []
var building_nurseries: PackedInt32Array = []
## De même pour l'école des mousses d'une cabane de pêcheur.
var building_schools: PackedInt32Array = []
## Et la charpenterie fine d'une scierie.
var building_carpentries: PackedInt32Array = []
## Où le joueur a posé les extensions de ses exploitations. Visible par tous.
var extension_spots: Array[ExtensionSpot] = []
## Solidité perdue par chacun, dans le même ordre : 0 pour un bâtiment intact. Visible
## par ceux qui voient le port ; vide pour les autres.
var building_damage: PackedFloat32Array = []
## Première colonie d'un joueur sans scierie ni chantier de scierie : elle garde de quoi en
## bâtir une. Seul le propriétaire le sait.
var is_keeping_wood: bool = false
## Son Fort est agrandi par la compétence « Grand fort ». Visible de tous ; tenu à jour par
## `PlayerView`.
var has_grand_fort: bool = false
## Son phare est éteint, faute d'huile ou par son propriétaire. Visible de tous : une lumière
## se voit de loin.
var is_light_out: bool = false
## Son propriétaire a éteint son phare. Lui seul le sait.
var is_light_turned_off: bool = false
## Secondes avant la fin du navire en construction, ou 0.
var build_time_left: float = 0.0
## Durée fixée à la commande : un chantier naval fini entre-temps n'y change rien.
var build_duration: float = 0.0
## Ce que le port a payé pour ce navire, à rendre s'il est annulé. Reste chez l'hôte.
var build_payment: Dictionary[int, int] = {}

## Canons et boulets finis, gardés ici, par sorte. Ceux à fabriquer, un lot par entrée, le premier en
## cours, et secondes avant la fin de ce lot. Seul le propriétaire les connaît.
var armory: Dictionary[int, int] = {}
var forge_queue: Array[int] = []
## Barque de pêche de sa cabane, ou 0 tant qu'il n'en a jamais eu. Coulée, elle garde son
## numéro : `FishingSystem` la refait sur ordre. Connue du propriétaire seul.
var boat_id: int = 0
var forge_time_left: float = 0.0

## Secondes avant la fin de la fête d'un village, ou 0. Visible par ceux qui voient ce village.
var feast_time_left: float = 0.0

## Recrue déjà payée, dont les porteurs apportent l'équipement à la caserne : le type de
## son ordre, ou "". Seul le propriétaire la connaît. Ce que le port a payé pour elle
## reste chez l'hôte.
var recruit_order: StringName = &""
var recruit_payment: Dictionary[int, int] = {}

## Routes de la porte du dépôt à celle de chaque bâtiment et de chaque exploitation.
## Visibles par tous, comme les bâtiments.
var roads: Array[PackedVector2Array] = []
## Milieu de ce que chacune dessert, dans le même ordre. Reste chez l'hôte.
var road_ends: PackedVector2Array = []

## Raffinage, par ressource fabriquée : secondes avant la prochaine cargaison, et ce
## que le joueur a arrêté. Seul le propriétaire les connaît.
var refining: Dictionary[int, float] = {}
var paused_products: Array[int] = []

## Commande de la métropole proposée ou en cours, ou null, et secondes avant la
## prochaine. Seul le propriétaire les connaît.
var commission: Commission
## Seconde commande proposée à la place, avec la compétence « Commandes au choix », ou null.
var other_commission: Commission
var commission_wait: float = 0.0

## Joueur dont les soldats prennent ce port, ou 0, et secondes avant la prise. Seuls
## lui et le propriétaire les connaissent.
var capturer_id: int = 0
var capture_time_left: float = 0.0

# Reste chez l'hôte :
## Secondes avant que ce port rappelle le navire de commerce, le contrebandier et la
## flotte des Indes.
var company_wait: float = 0.0
var smuggler_wait: float = 0.0
var fleet_wait: float = 0.0
## Secondes avant qu'une autre charrette de chantier quitte le dépôt.
var cart_wait: float = 0.0
## Dernière prise dont le propriétaire a été prévenu.
var capture_alert_time: float = -INF
## Secondes pendant lesquelles ce port, déjà volé, est à l'abri des ouistitis.
var theft_wait: float = 0.0
## Le phare a pris son huile pour cette nuit, ou en manque.
var is_light_fed: bool = false
var is_light_starved: bool = false
## Recharge restante des canons, en secondes.
var cannon_reload: float = 0.0
## Celle du fusil de la guérite des coureurs des bois.
var watchtower_reload: float = 0.0
## Ressource de la dernière commande : la suivante en demande une autre.
var last_commission_goods: int = Goods.NONE


## Vrai si le joueur a arrêté cet atelier. Seul le propriétaire le sait.
func is_stopped(index: int) -> bool:
	return Building.PRODUCTS.get(buildings[index], Goods.NONE) in paused_products


func is_feasting() -> bool:
	return feast_time_left > 0.0


func stock_of(goods: int) -> int:
	if goods == Goods.HAPPINESS:
		return happiness.points if happiness != null else 0
	return stockpile.get(goods, 0)


func add_goods(goods: int) -> void:
	if goods == Goods.HAPPINESS:
		happiness.points += 1
		return
	stockpile[goods] = stock_of(goods) + 1


func take_goods(goods: int) -> void:
	assert(stock_of(goods) > 0)
	if goods == Goods.HAPPINESS:
		happiness.points -= 1
		return
	stockpile[goods] -= 1


func in_armory(gun: int) -> int:
	return armory.get(gun, 0)


## Un nombre négatif en retire.
func store_arms(gun: int, count: int) -> void:
	assert(in_armory(gun) + count >= 0)
	armory[gun] = in_armory(gun) + count
	if armory[gun] == 0:
		armory.erase(gun)


## Ressources que ce port peut fournir, maintenant ou plus tard.
func offered_goods() -> Array[int]:
	return Goods.ALL.filter(
		func(goods: int) -> bool:
			return (
				goods in harvestable and not (trains_marmosets and goods == Goods.FURS) or stock_of(goods) > 0
				or goods in products() or goods in harvests()
				or goods == Goods.INDIGO and indigo_level > 0
			)
	)


## Ce que ses bâtiments récoltent seuls, comme une scierie.
func harvests() -> Array[int]:
	var found: Array[int] = []
	for building: int in Building.HARVESTS:
		if has_building(building):
			found.append(Building.HARVESTS[building])
	return found


## Ressources que ses bâtiments fabriquent.
func products() -> Array[int]:
	var made: Array[int] = []
	for building: int in Building.PRODUCTS:
		if has_building(building):
			made.append(Building.PRODUCTS[building])
	return made


## Temps pour fabriquer une cargaison au niveau actuel du bâtiment.
func refining_time(balance: Balance, product: int) -> float:
	var building: int = Building.PRODUCTS.find_key(product)
	return balance.refining_time_at(owner_id, building_level(building))


func has_building(building: int) -> bool:
	return building in buildings


## Charrettes de chantier de ce port.
func max_site_carts(balance: Balance) -> int:
	return balance.site_carts[level - 1] + balance.skill_bonus(owner_id, &"site_carts")


## Niveau de l'exploitation de cette ressource. Celui d'une scierie est dans
## `building_levels`.
func opened_level(goods: int) -> int:
	return opened_levels.get(goods, 1)


func add_building(building: int, place: Vector2, turn: int = 0) -> void:
	buildings.append(building)
	building_places.append(place)
	building_turns.append(turn)
	building_levels.append(1)
	building_reserves.append(0)
	building_saws.append(0)
	building_nurseries.append(0)
	building_schools.append(0)
	building_carpentries.append(0)
	building_damage.append(0.0)


## Le niveau de la meilleure école des mousses de la colonie : 0 sans école. Un navire lancé ici
## en profite (`LaunchSystem`).
func school_level() -> int:
	var best: int = 0
	for level: int in building_schools:
		best = maxi(best, level)
	return best


## Le niveau de la meilleure charpenterie fine de la colonie : 0 sans charpenterie. Elle rend tous
## ses bâtiments plus solides (`solidity_of`).
func carpentry_level() -> int:
	var best: int = 0
	for level: int in building_carpentries:
		best = maxi(best, level)
	return best


## Ce qu'un bâtiment encaisse avant de tomber : sa solidité de niveau, plus ce que donne la
## charpenterie de la colonie.
func solidity_of(balance: Balance, index: int) -> float:
	return balance.building_solidity(owner_id, building_levels[index]) * (
		1.0 + balance.carpentry_bonus_at(carpentry_level())
	)


## Sa place redevient libre, et son effet disparaît.
func remove_building(index: int) -> void:
	var product: int = Building.PRODUCTS.get(buildings[index], Goods.NONE)
	refining.erase(product)
	paused_products.erase(product)
	extension_spots = extension_spots.filter(func(spot: ExtensionSpot) -> bool:
		return not spot.is_at(building_places[index])
	)
	buildings.remove_at(index)
	building_places.remove_at(index)
	building_turns.remove_at(index)
	building_levels.remove_at(index)
	building_reserves.remove_at(index)
	building_saws.remove_at(index)
	building_nurseries.remove_at(index)
	building_schools.remove_at(index)
	building_carpentries.remove_at(index)
	building_damage.remove_at(index)


## 0 si le bâtiment est intact, ou si l'on ne voit pas le port.
func damage_of(index: int) -> float:
	return building_damage[index] if index < building_damage.size() else 0.0


func end_capture() -> void:
	capturer_id = 0
	capture_time_left = 0.0


## Rang du bâtiment posé à cette place, ou -1.
func building_at(place: Vector2) -> int:
	for index: int in building_places.size():
		if building_places[index].is_equal_approx(place):
			return index
	return -1


## Niveau du meilleur exemplaire, ou 0.
func building_level(building: int) -> int:
	var best: int = 0
	for index: int in buildings.size():
		if buildings[index] == building:
			best = maxi(best, building_levels[index])
	return best


## Places prises par les bâtiments et les chantiers. `sites` : travaux du port.
func taken_places(sites: Array[Worksite]) -> PackedVector2Array:
	var places: PackedVector2Array = building_places.duplicate()
	for site: Worksite in sites:
		if site.kind == Worksite.Kind.BUILDING:
			places.append(site.place)
	return places


## Places pour chaque ressource.
func stockpile_limit(balance: Balance) -> int:
	var warehouse: int = building_level(Building.WAREHOUSE)
	var extra: int = balance.warehouse_stockpile[warehouse - 1] if warehouse > 0 else 0
	return balance.stockpile_limit(level) + extra + balance.skill_bonus(owner_id, &"stockpile")


func ship_build_time(balance: Balance) -> float:
	return balance.ship_build_time_at(owner_id, building_level(Building.SHIPYARD))


## Du milieu du bâtiment qui se dresse là à ses murs.
func radius_at(balance: Balance, place: Vector2) -> float:
	var index: int = building_at(place)
	return balance.radius_of(buildings[index] if index >= 0 else Building.NONE)


## Le joueur du port a la compétence « Grand fort » et un Fort à agrandir.
func is_fort_grand(balance: Balance) -> bool:
	return has_building(Building.FORT) and balance.skill_bonus(owner_id, &"fort_cannons") > 0


func cannons(balance: Balance) -> int:
	var count: int = 0
	for guns: int in batteries(balance).values():
		count += guns
	return count


## Ses canons, tous visibles, par endroit : sa petite tour (`Building.NONE`), le Fort et la Tour.
## Un village indigène n'a pas de petite tour.
## Un port sans aucun des trois ne tire pas.
func batteries(balance: Balance) -> Dictionary[int, int]:
	var guns: Dictionary[int, int] = {}
	if level >= balance.port_gun_level and balance.factions.get(owner_id) != Faction.ISLANDER:
		guns[Building.NONE] = 1
	var fort: int = building_level(Building.FORT)
	if fort > 0:
		guns[Building.FORT] = (
			balance.fort_cannons[fort - 1] + balance.skill_bonus(owner_id, &"fort_cannons")
		)
	var tower: int = building_level(Building.TOWER)
	if tower > 0:
		guns[Building.TOWER] = balance.tower_cannons[tower - 1]
	return guns


## Vitesse d'une de ses exploitations, dont la maison est à ce niveau. La mission
## s'y ajoute pour l'or, le moulin de ce niveau pour un champ.
func harvest_speed(
	balance: Balance, goods: int = Goods.NONE, house_level: int = 1, p_mill_level: int = 0
) -> float:
	return (
		(
			1.0 + balance.exploitation_speed[house_level - 1] + balance.mill_speed_at(p_mill_level)
			+ UniqueBuilding.harvest_speed(balance, self, goods)
		)
		* balance.skill_factor(owner_id, &"harvest_speed")
	)


## Part de sa vitesse que garde cette exploitation la nuit : rien, sauf un camp de trappeurs qui a
## des coureurs des bois.
func night_share(balance: Balance, goods: int) -> float:
	return balance.runners_night_share_at(runners_level) if goods == Goods.FURS else 0.0


func is_building() -> bool:
	return build_time_left > 0.0


func is_recruiting() -> bool:
	return not recruit_order.is_empty()


## Route qui mène à ce bâtiment ou à ce gisement, ou rien.
func road_to(place: Vector2) -> PackedVector2Array:
	for index: int in road_ends.size():
		if road_ends[index].is_equal_approx(place):
			return roads[index]
	return []


## Part du navire déjà construite, de 0 à 1.
func build_progress() -> float:
	return 1.0 - build_time_left / build_duration if is_building() else 0.0


## Un adversaire voit le port, son niveau et ses bâtiments, pas son stock ni sa construction.
func to_dict(for_owner: bool) -> Dictionary:
	var data: Dictionary = {
		"id": id, "owner_id": owner_id, "position": position, "level": level,
		"port_name": port_name,
		"buildings": PackedInt64Array(buildings), "building_places": building_places,
		"building_turns": building_turns,
		"building_levels": building_levels, "opened": PackedInt64Array(opened),
		"opened_levels": opened_levels.duplicate(), "opened_turns": opened_turns.duplicate(),
		"reserve_levels": reserve_levels.duplicate(), "mill_level": mill_level,
		"bakery_level": bakery_level,
		"indigo_level": indigo_level, "runners_level": runners_level,
		"building_reserves": building_reserves, "building_saws": building_saws,
		"building_nurseries": building_nurseries, "building_schools": building_schools,
		"building_carpentries": building_carpentries,
		"extension_spots": extension_spots.map(
			func(spot: ExtensionSpot) -> Dictionary: return spot.to_dict()
		),
		"building_damage": building_damage, "capturer_id": capturer_id,
		"capture_time_left": capture_time_left, "roads": roads.duplicate(),
		"is_light_out": is_light_out,
		"has_grand_fort": has_grand_fort, "feast_time_left": feast_time_left,
	}
	if for_owner:
		data["harvestable"] = PackedInt64Array(harvestable)
		data["trains_marmosets"] = trains_marmosets
		data["training_time_left"] = training_time_left
		data["is_keeping_wood"] = is_keeping_wood
		data["is_light_turned_off"] = is_light_turned_off
		data["stockpile"] = stockpile.duplicate()
		data["build_time_left"] = build_time_left
		data["build_duration"] = build_duration
		data["armory"] = armory.duplicate()
		data["forge_queue"] = PackedInt64Array(forge_queue)
		data["forge_time_left"] = forge_time_left
		data["boat_id"] = boat_id
		data["recruit_order"] = recruit_order
		data["soldier_savings"] = soldier_savings
		data["refining"] = refining.duplicate()
		data["paused_products"] = PackedInt64Array(paused_products)
		data["commission_wait"] = commission_wait
		if commission != null:
			data["commission"] = commission.to_dict()
		if other_commission != null:
			data["other_commission"] = other_commission.to_dict()
	return data


static func from_dict(data: Dictionary) -> Port:
	var port := Port.new()
	port.id = data["id"]
	port.owner_id = data["owner_id"]
	port.port_name = data["port_name"]
	port.position = data["position"]
	port.level = data["level"]
	port.buildings.assign(Array(data["buildings"] as PackedInt64Array))
	port.building_places = data["building_places"]
	port.building_turns = data["building_turns"]
	port.building_levels = data["building_levels"]
	port.building_damage = data["building_damage"]
	port.capturer_id = data["capturer_id"]
	port.capture_time_left = data["capture_time_left"]
	port.roads.assign(data["roads"] as Array)
	port.has_grand_fort = data["has_grand_fort"]
	port.feast_time_left = data["feast_time_left"]
	port.is_light_out = data["is_light_out"]
	port.opened.assign(Array(data["opened"] as PackedInt64Array))
	port.opened_levels.assign(data["opened_levels"] as Dictionary)
	port.opened_turns.assign(data["opened_turns"] as Dictionary)
	port.reserve_levels.assign(data["reserve_levels"] as Dictionary)
	port.mill_level = data["mill_level"]
	port.bakery_level = data["bakery_level"]
	port.indigo_level = data["indigo_level"]
	port.runners_level = data["runners_level"]
	port.building_reserves = data["building_reserves"]
	port.building_saws = data["building_saws"]
	port.building_nurseries = data["building_nurseries"]
	port.building_schools = data["building_schools"]
	port.building_carpentries = data["building_carpentries"]
	for spot: Dictionary in data["extension_spots"]:
		port.extension_spots.append(ExtensionSpot.from_dict(spot))
	port.harvestable.assign(Array(data.get("harvestable", PackedInt64Array()) as PackedInt64Array))
	port.trains_marmosets = data.get("trains_marmosets", false)
	port.training_time_left = data.get("training_time_left", 0.0)
	port.is_keeping_wood = data.get("is_keeping_wood", false)
	port.is_light_turned_off = data.get("is_light_turned_off", false)
	port.stockpile.assign(data.get("stockpile", {}) as Dictionary)
	port.build_time_left = data.get("build_time_left", 0.0)
	port.build_duration = data.get("build_duration", 0.0)
	port.armory.assign(data.get("armory", {}) as Dictionary)
	port.forge_queue.assign(Array(data.get("forge_queue", PackedInt64Array()) as PackedInt64Array))
	port.forge_time_left = data.get("forge_time_left", 0.0)
	port.boat_id = data.get("boat_id", 0)
	port.recruit_order = data.get("recruit_order", &"")
	port.soldier_savings = data.get("soldier_savings", 0)
	port.refining.assign(data.get("refining", {}) as Dictionary)
	port.paused_products.assign(
		Array(data.get("paused_products", PackedInt64Array()) as PackedInt64Array)
	)
	port.commission_wait = data.get("commission_wait", 0.0)
	if data.has("commission"):
		port.commission = Commission.from_dict(data["commission"] as Dictionary)
	if data.has("other_commission"):
		port.other_commission = Commission.from_dict(data["other_commission"] as Dictionary)
	return port
