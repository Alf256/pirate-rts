class_name Match
extends RefCounted
## État complet de la partie, connu de l'hôte seul. Les systèmes le modifient.

## Envoyé au joueur dont les limites de navires et de ports augmentent.
const TIER_REACHED: StringName = &"tier_reached"

var balance: Balance
var target_score: int
var map: SeaMap
var navigation: Navigation
var land: LandNavigation
var time: float = 0.0
## Plus rien ne bouge et aucun ordre n'est accepté.
var is_over: bool = false
var players: Dictionary[int, Player] = {}
var ships: Dictionary[int, Ship] = {}
var ports: Dictionary[int, Port] = {}
var port_sites: Dictionary[int, PortSite] = {}
var porters: Dictionary[int, Porters] = {}
var farm_carts: Dictionary[int, FarmCart] = {}
var site_carts: Dictionary[int, SiteCart] = {}
## Travaux en cours dans les ports.
var worksites: Dictionary[int, Worksite] = {}
## Unités de soldats, à terre et en mer.
var soldiers: Dictionary[int, Soldiers] = {}
var storms: Dictionary[int, Storm] = {}
var wind := Wind.new()
## Barils de poudre dont la mèche brûle.
var barrels: Dictionary[int, PowderBarrel] = {}
## Ouistitis partis voler, loin de leur dresseur.
var marmosets: Dictionary[int, Marmoset] = {}
## Épaves des navires amiraux, par identifiant de leur propriétaire.
var wrecks: Dictionary[int, Wreck] = {}
## Reliques à rapporter, par identifiant de leur propriétaire.
var relics: Dictionary[int, Relic] = {}
## Navires sans joueur des quêtes maritimes.
var convoys: Dictionary[int, Convoy] = {}
var whales: Dictionary[int, Whale] = {}
## Bancs de poissons, par numéro.
var shoals: Dictionary[int, FishShoal] = {}
var derelicts: Dictionary[int, Derelict] = {}
## Épaves dont chaque joueur se souvient, par identifiant : voir `DerelictSystem`.
var known_derelicts: Dictionary[int, Dictionary] = {}
## Baleines qui ont fui un harpon : elles reparaîtront ailleurs.
var whales_away: Array[Whale] = []
var pods: Array[WhalePod] = []
## Bancs à naître, et dans combien de secondes.
var pods_due: PackedFloat32Array = []
## Traces laissées par les navires, de la plus ancienne à la plus récente.
var wake_trails: Array[WakeTrail] = []
## Tire au sort ce que devient chaque boulet d'un navire.
var dice := RandomNumberGenerator.new()
## Tirage de l'ambiance, envoyé à tous. Il ne sert qu'à l'affichage et ne vient pas de `dice` :
## personne ne doit pouvoir prévoir les tirs.
var sky_seed: int = _draw_sky()
## Arbres abattus, par leur rang dans la forêt de la carte.
var felled: Dictionary[int, bool] = {}
## Parmi eux, ceux que des boulets ont brisés : seuls ceux qui ont vu la place le savent.
var shelled: Dictionary[int, bool] = {}
## Terre remuée par les boulets, puis pour chaque carré ses arbres brisés et son dernier numéro.
var ground := ShapedGround.new()
var ground_trees: Dictionary[Vector2i, PackedInt32Array] = {}
var ground_versions: Dictionary[Vector2i, int] = {}
## Ce que chaque joueur en a vu, par identifiant : un `GroundSystem.Known` par carré.
var known_ground: Dictionary[int, Dictionary] = {}
## Parmi eux, ceux que l'on revoit : leur stade, une valeur de `RegrowthSystem`.
var growth: Dictionary[int, int] = {}
## Arbres dont la repousse avance à cette seconde de la partie.
var regrowth: Dictionary[int, PackedInt32Array] = {}
## Heures de retour des animaux pris, par rang de leur gisement sur la carte.
var hunted: Dictionary[int, PackedFloat32Array] = {}
## Sol autour de chaque port, découpé à sa première route.
var road_grounds: Dictionary[int, RoadGround] = {}
## Voyages en cours, par identifiant de navire.
var voyages: Dictionary[int, Voyage] = {}

var _next_id: int = 1
var _events: Dictionary[int, Array] = {}


func _init(
	p_balance: Balance, p_target_score: int, p_map: SeaMap = SeaMap.open_sea()
) -> void:
	balance = p_balance
	target_score = p_target_score
	map = p_map
	navigation = Navigation.new(map, balance.ship_coast_clearance)
	land = LandNavigation.new(map)


func add_player(id: int, faction: int) -> Player:
	var player := Player.new()
	player.id = id
	player.faction = faction
	player.skill_points = balance.starting_skill_points
	players[id] = player
	# La même liste : ce qu'il apprend compte aussitôt.
	balance.skills[id] = player.skills
	balance.factions[id] = faction
	_events[id] = []
	apply_limits(player)
	return player


## Il porte d'office tous ses canons, à courte portée, et une soute pleine. `LaunchSystem` les retire à un navire
## construit.
func add_ship(
	owner_id: int, position: Vector2, heading: float = 0.0, ship_class: int = ShipClass.NONE
) -> Ship:
	var ship := Ship.new()
	ship.id = new_id()
	ship.owner_id = owner_id
	ship.ship_name = ShipNames.pick(faction_of(owner_id), _ship_names())
	ship.position = position
	ship.heading = heading
	ship.type = ShipType.of_faction(faction_of(owner_id))
	ship.ship_class = ship_class
	ship.hull = balance.max_hull_of(ship)
	balance.arm(ship, faction_of(owner_id))
	ships[ship.id] = ship
	return ship


## Un navire peut n'avoir aucun joueur : voir `Neutral`.
func faction_of(owner_id: int) -> int:
	return Neutral.faction_of(owner_id, players)


func _ship_names() -> Array[String]:
	var names: Array[String] = []
	for ship: Ship in ships.values():
		names.append(ship.ship_name)
	for voyage: Voyage in voyages.values():
		names.append(voyage.ship.ship_name)
	return names


func add_port(owner_id: int, position: Vector2) -> Port:
	var port := Port.new()
	port.id = new_id()
	port.owner_id = owner_id
	port.happiness = players[owner_id].happiness
	port.position = position
	var taken: Array[String] = []
	for other: Port in ports.values():
		taken.append(other.port_name)
	port.port_name = PortNames.pick(players[owner_id].faction, taken)
	_find_harvestable(port)
	ports[port.id] = port
	return port


## Change le port de camp, avec son stock, ses canons gardés, ses bâtiments et ses
## exploitations. Les chantiers, les canons en fabrication, la fête et le dressage en
## cours sont perdus. Un navire en construction est annulé et remboursé, comme une commande de la
## métropole en cours.
func transfer_port(port: Port, new_owner_id: int) -> void:
	for site: Worksite in worksites_of(port):
		worksites.erase(site.id)
	if port.is_building():
		port.build_time_left = 0.0
		Cost.give_back(port, port.build_payment)
		port.build_payment = {}
	SoldiersSystem.cancel_recruit(self, port)
	TradingPostSystem.cancel(self, port)
	# Une solidité gagnée ou perdue avec les compétences garde la même part de dégâts.
	var solidity: float = (
		balance.skill_factor(new_owner_id, &"solidity")
		/ balance.skill_factor(port.owner_id, &"solidity")
	)
	for index: int in port.building_damage.size():
		port.building_damage[index] *= solidity
	port.owner_id = new_owner_id
	port.happiness = players[new_owner_id].happiness
	port.refining.clear()
	port.paused_products.clear()
	port.forge_queue.clear()
	port.forge_time_left = 0.0
	port.feast_time_left = 0.0
	port.training_time_left = 0.0
	port.end_capture()
	_find_harvestable(port)


## Ce que l'on peut exploiter autour de ce port dépend aussi de son camp.
func _find_harvestable(port: Port) -> void:
	port.harvestable.clear()
	for deposit: Deposit in map.deposits_within(port.position, balance.harvest_range):
		if deposit.goods not in port.harvestable and Deposit.can_open(
			deposit.goods, players[port.owner_id].faction
		):
			port.harvestable.append(deposit.goods)
	if not map.forest().reachable(port.position, balance.harvest_range).is_empty():
		port.harvestable.append(Goods.WOOD)
	port.harvestable.sort()
	port.trains_marmosets = (
		Goods.FURS in port.harvestable and players[port.owner_id].faction == Faction.ISLANDER
	)


## Travaux de ce port, les plus anciens d'abord.
func worksites_of(port: Port) -> Array[Worksite]:
	return worksites.values().filter(
		func(site: Worksite) -> bool: return site.port_id == port.id
	)


func site_carts_of(port: Port) -> Array[SiteCart]:
	return site_carts.values().filter(
		func(cart: SiteCart) -> bool: return cart.port_id == port.id
	)


## Ceux qui servent ce bâtiment du port, ou null.
func porters_for(port: Port, building: int) -> Porters:
	for pair: Porters in porters.values():
		if pair.port_id == port.id and pair.building == building:
			return pair
	return null


## Toutes les charrettes : celles des bâtiments, des exploitations, puis des chantiers.
func carts() -> Array[Cart]:
	var all: Array[Cart] = []
	all.assign(porters.values() + farm_carts.values() + site_carts.values())
	return all


func cart(id: int) -> Cart:
	return porters.get(id, farm_carts.get(id, site_carts.get(id)))


## Charrette de l'exploitation bâtie à cette place, ou null.
func farm_cart_at(place: Vector2) -> FarmCart:
	for cart: FarmCart in farm_carts.values():
		if cart.place.is_equal_approx(place):
			return cart
	return null


## Charrette du gisement que ce port exploite, ou null.
func farm_cart_for(port: Port, goods: int) -> FarmCart:
	for cart: FarmCart in farm_carts.values():
		if (
			cart.port_id == port.id and cart.goods == goods and cart.building == Building.NONE
		):
			return cart
	return null


## `weapon` : celle d'une unité spéciale, ou rien pour l'unité ordinaire du camp.
func add_soldiers(owner_id: int, position: Vector2, weapon: int = -1) -> Soldiers:
	var unit := Soldiers.new()
	unit.id = new_id()
	unit.owner_id = owner_id
	unit.faction = players[owner_id].faction
	unit.position = position
	unit.weapon = weapon if weapon >= 0 else SoldiersWeapon.of_faction(players[owner_id].faction)[0]
	unit.count = balance.unit_size_of(unit)
	if unit.weapon == SoldiersWeapon.MARMOSETS:
		unit.marmosets = balance.marmosets_per_trainer
	soldiers[unit.id] = unit
	return unit


func soldiers_aboard(ship_id: int) -> Array[Soldiers]:
	return soldiers.values().filter(
		func(unit: Soldiers) -> bool: return unit.ship_id == ship_id
	)


## Ports du joueur, du plus ancien au plus récent.
func ports_of(player_id: int) -> Array[Port]:
	return ports.values().filter(
		func(port: Port) -> bool: return port.owner_id == player_id
	)


func add_port_site(position: Vector2) -> PortSite:
	var site := PortSite.new()
	site.id = new_id()
	site.position = position
	port_sites[site.id] = site
	return site


## Navires du joueur, y compris ceux en Europe. Un navire marchand n'en fait pas partie.
func fleet_size(player_id: int) -> int:
	var count: int = 0
	for ship: Ship in ships.values():
		count += int(
			ship.owner_id == player_id and not ship.is_trader and not ship.is_fishing_boat()
		)
	for voyage: Voyage in voyages.values():
		count += int(voyage.ship.owner_id == player_id)
	return count


## Un navire en construction réserve sa place, mais ne fait pas partie de la flotte.
func has_fleet_room(player_id: int) -> bool:
	var places_used: int = fleet_size(player_id)
	for port: Port in ports.values():
		places_used += int(port.owner_id == player_id and port.is_building())
	return places_used < players[player_id].max_ships


## Identifiant unique dans la partie, commun aux navires, ports et emplacements.
func new_id() -> int:
	var id: int = _next_id
	_next_id += 1
	return id


func add_score(player_id: int, points: int) -> void:
	assert(points >= 0, "Le score ne baisse jamais")
	var player: Player = players[player_id]
	var previous: Balance.Tier = balance.tier_for(player.score)
	player.score += points
	apply_limits(player)
	if balance.tier_for(player.score) != previous:
		emit_event(MatchEvent.create(TIER_REACHED, {
			"max_ships": player.max_ships,
			"max_ports": player.max_ports,
		}), [player_id])


## Sans destinataire précisé, tous les joueurs reçoivent l'événement. S'il révèle
## la position d'un navire, les destinataires viennent de FogOfWar.witnesses : une liste
## vide veut dire que personne ne l'a vu.
func emit_event(event: MatchEvent, audience: Array[int] = players.keys()) -> void:
	for player_id: int in audience:
		_events[player_id].append(event)


func take_events(player_id: int) -> Array[MatchEvent]:
	var taken: Array[MatchEvent] = []
	taken.assign(_events[player_id])
	_events[player_id] = []
	return taken


func apply_limits(player: Player) -> void:
	var tier: Balance.Tier = balance.tier_for(player.score)
	player.max_ships = (
		tier.max_ships + balance.starting_fleet_of(player.faction).size()
		+ balance.skill_bonus(player.id, &"max_ships")
	)
	player.max_ports = tier.max_ports


static func _draw_sky() -> int:
	var random := RandomNumberGenerator.new()
	random.randomize()
	return random.randi_range(1, 1 << 30)
