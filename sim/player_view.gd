class_name PlayerView
extends RefCounted
## Ce qu'un joueur a le droit de voir, copié de l'état de l'hôte.

var player_id: int
var time: float
var target_score: int
var is_trial: bool
var players: Dictionary[int, Player] = {}
var ships: Dictionary[int, Ship] = {}
var ports: Dictionary[int, Port] = {}
var port_sites: Dictionary[int, PortSite] = {}
## Ceux du joueur, et ceux des autres qui marchent là où il voit.
var porters: Dictionary[int, Porters] = {}
var farm_carts: Dictionary[int, FarmCart] = {}
## Arbres que chaque scierie abat en ce moment, par sa place : ceux que le joueur voit.
var fellings: Dictionary[Vector2, PackedInt32Array] = {}
var site_carts: Dictionary[int, SiteCart] = {}
var worksites: Dictionary[int, Worksite] = {}
## À terre ou à bord, là où le joueur voit.
var soldiers: Dictionary[int, Soldiers] = {}
## Celles dont il voit au moins une partie.
var storms: Dictionary[int, Storm] = {}
## Le même pour tous.
var wind := Wind.new()
## Tirage de l'ambiance, le même pour tous : voir `Ambience`.
var sky_seed: int = 0
## Morceaux de sillage à portée de vue, sans dire quel navire les a laissés.
var wake_trails: Array[WakeTrail] = []
## Barils de poudre qu'il voit.
var barrels: Dictionary[int, PowderBarrel] = {}
## Les ouistitis partis voler, au joueur ou là où il voit.
var marmosets: Dictionary[int, Marmoset] = {}
## L'épave du joueur, où qu'elle soit, et celles qu'il voit, par propriétaire.
var wrecks: Dictionary[int, Wreck] = {}
## Celle que ce joueur doit rapporter à une mission, ou null.
var relic: Relic
## Baleines en surface qu'il voit ou dont il aperçoit le souffle.
var whales: Dictionary[int, Whale] = {}
## Bancs de poissons à portée de vue.
var shoals: Dictionary[int, FishShoal] = {}
## Épaves à explorer que le joueur a vues, même si un autre les a vidées depuis.
var derelicts: Dictionary[int, Derelict] = {}
## Animaux restants des gisements de gibier que le joueur connaît, par leur rang sur la
## carte.
var game_left: Dictionary[int, int] = {}
## Navires du joueur en Europe. Il ne voit pas ceux des autres.
var voyages: Dictionary[int, Voyage] = {}


static func capture(state: Match, p_player_id: int) -> PlayerView:
	var view := PlayerView.new()
	view.player_id = p_player_id
	view.time = state.time
	view.target_score = state.target_score
	view.is_trial = state.balance.is_trial
	view.sky_seed = state.sky_seed
	for player: Player in state.players.values():
		view.players[player.id] = Player.from_dict(player.to_dict())
		if player.id != p_player_id:
			view.players[player.id].hide_secrets(state.balance)
	for ship: Ship in state.ships.values():
		if FogOfWar.sees_ship(state, p_player_id, ship):
			var copy: Ship = Ship.from_dict(ship.to_dict(ship.owner_id == p_player_id))
			if ship.owner_id != p_player_id:
				# Une coque trop solide trahirait les compétences de l'adversaire.
				copy.hull /= state.balance.ship_skill_factor(ship, &"hull")
			view.ships[ship.id] = copy
	for ship: Ship in view.ships.values():
		# Ces baleinières trahiraient un navire que le joueur ne voit pas.
		if not view.ships.has(ship.boats_target_id):
			ship.recall_boats()
	for port: Port in state.ports.values():
		var copy: Port = Port.from_dict(port.to_dict(port.owner_id == p_player_id))
		copy.has_grand_fort = port.is_fort_grand(state.balance)
		if p_player_id not in [port.owner_id, port.capturer_id]:
			# Des dégâts ou une prise trahiraient des soldats cachés.
			copy.end_capture()
			if not FogOfWar.sees(state, p_player_id, port.position):
				copy.building_damage = []
				copy.feast_time_left = 0.0
				copy.port_name = ""
			for index: int in copy.building_damage.size():
				copy.building_damage[index] /= state.balance.skill_factor(port.owner_id, &"solidity")
		if port.owner_id == p_player_id:
			copy.happiness = view.players[p_player_id].happiness
		view.ports[port.id] = copy
	for site: PortSite in state.port_sites.values():
		var copy: PortSite = PortSite.from_dict(site.to_dict())
		if not FogOfWar.sees_founding(state, p_player_id, site):
			copy.release()
		view.port_sites[site.id] = copy
	for pair: Porters in state.porters.values():
		if pair.owner_id == p_player_id or (
			pair.is_outside() and FogOfWar.sees(state, p_player_id, pair.position)
		):
			view.porters[pair.id] = Porters.from_dict(pair.to_dict(pair.owner_id == p_player_id))
	for cart: FarmCart in state.farm_carts.values():
		if cart.owner_id == p_player_id or (
			cart.has_road and not cart.is_resting
			and FogOfWar.sees(state, p_player_id, cart.position)
		):
			view.farm_carts[cart.id] = FarmCart.from_dict(cart.to_dict(cart.owner_id == p_player_id))
	view.fellings = Woodcutting.seen_by(state, p_player_id)
	for cart: SiteCart in state.site_carts.values():
		if cart.owner_id == p_player_id or (
			cart.is_outside() and FogOfWar.sees(state, p_player_id, cart.position)
		):
			view.site_carts[cart.id] = SiteCart.from_dict(cart.to_dict(cart.owner_id == p_player_id))
	for site: Worksite in state.worksites.values():
		if site.owner_id == p_player_id or FogOfWar.sees(state, p_player_id, site.place):
			view.worksites[site.id] = Worksite.from_dict(site.to_dict(site.owner_id == p_player_id))
	for unit: Soldiers in state.soldiers.values():
		if FogOfWar.sees_soldiers(state, p_player_id, unit):
			view.soldiers[unit.id] = Soldiers.from_dict(unit.to_dict(unit.owner_id == p_player_id))
	for storm: Storm in state.storms.values():
		if FogOfWar.sees_storm(state, p_player_id, storm):
			view.storms[storm.id] = Storm.from_dict(storm.to_dict())
	view.wind = Wind.from_dict(state.wind.to_dict())
	for trail: WakeTrail in FogOfWar.seen_trails(state, p_player_id):
		view.wake_trails.append(trail.copy())
	for barrel: PowderBarrel in state.barrels.values():
		if FogOfWar.sees(state, p_player_id, barrel.position):
			view.barrels[barrel.id] = PowderBarrel.from_dict(barrel.to_dict())
	for marmoset: Marmoset in state.marmosets.values():
		if marmoset.owner_id == p_player_id or FogOfWar.sees(state, p_player_id, marmoset.position):
			view.marmosets[marmoset.id] = Marmoset.from_dict(
				marmoset.to_dict(marmoset.owner_id == p_player_id)
			)
	view.game_left = HuntingSystem.seen_by(state, p_player_id)
	for whale: Whale in state.whales.values():
		if FogOfWar.sees_whale(state, p_player_id, whale):
			view.whales[whale.id] = Whale.from_dict(
				whale.to_dict(FogOfWar.sees(state, p_player_id, whale.position))
			)
	for shoal: FishShoal in state.shoals.values():
		if FogOfWar.sees(state, p_player_id, shoal.position):
			view.shoals[shoal.id] = FishShoal.from_dict(shoal.to_dict())
	view.derelicts = DerelictSystem.seen_by(state, p_player_id)
	for wreck: Wreck in state.wrecks.values():
		var is_own: bool = wreck.owner_id == p_player_id
		if is_own or FogOfWar.sees(state, p_player_id, wreck.position):
			view.wrecks[wreck.owner_id] = Wreck.from_dict(wreck.to_dict(is_own))
	if state.relics.has(p_player_id):
		view.relic = Relic.from_dict(state.relics[p_player_id].to_dict())
	for voyage: Voyage in state.voyages.values():
		if voyage.ship.owner_id == p_player_id:
			view.voyages[voyage.ship.id] = Voyage.from_dict(voyage.to_dict())
	return view


func to_dict() -> Dictionary:
	var players_data: Array[Dictionary] = []
	for player: Player in players.values():
		players_data.append(player.to_dict())
	var ships_data: Array[Dictionary] = []
	for ship: Ship in ships.values():
		ships_data.append(ship.to_dict(ship.owner_id == player_id))
	var ports_data: Array[Dictionary] = []
	for port: Port in ports.values():
		ports_data.append(port.to_dict(port.owner_id == player_id))
	var port_sites_data: Array[Dictionary] = []
	for site: PortSite in port_sites.values():
		port_sites_data.append(site.to_dict())
	var porters_data: Array[Dictionary] = []
	for pair: Porters in porters.values():
		porters_data.append(pair.to_dict(pair.owner_id == player_id))
	var farm_carts_data: Array[Dictionary] = []
	for cart: FarmCart in farm_carts.values():
		farm_carts_data.append(cart.to_dict(cart.owner_id == player_id))
	var site_carts_data: Array[Dictionary] = []
	for cart: SiteCart in site_carts.values():
		site_carts_data.append(cart.to_dict(cart.owner_id == player_id))
	var worksites_data: Array[Dictionary] = []
	for site: Worksite in worksites.values():
		worksites_data.append(site.to_dict(site.owner_id == player_id))
	var soldiers_data: Array[Dictionary] = []
	for unit: Soldiers in soldiers.values():
		soldiers_data.append(unit.to_dict(unit.owner_id == player_id))
	var storms_data: Array[Dictionary] = []
	for storm: Storm in storms.values():
		storms_data.append(storm.to_dict())
	var barrels_data: Array[Dictionary] = []
	for barrel: PowderBarrel in barrels.values():
		barrels_data.append(barrel.to_dict())
	var marmosets_data: Array[Dictionary] = []
	for marmoset: Marmoset in marmosets.values():
		marmosets_data.append(marmoset.to_dict(marmoset.owner_id == player_id))
	var wrecks_data: Array[Dictionary] = []
	for wreck: Wreck in wrecks.values():
		wrecks_data.append(wreck.to_dict(wreck.owner_id == player_id))
	var derelicts_data: Array[Dictionary] = []
	for derelict: Derelict in derelicts.values():
		derelicts_data.append(derelict.to_dict(true))
	var shoals_data: Array[Dictionary] = []
	for shoal: FishShoal in shoals.values():
		shoals_data.append(shoal.to_dict())
	var whales_data: Array[Dictionary] = []
	for whale: Whale in whales.values():
		whales_data.append(whale.to_dict(not whale.is_far))
	var voyages_data: Array[Dictionary] = []
	for voyage: Voyage in voyages.values():
		voyages_data.append(voyage.to_dict())
	return {
		"player_id": player_id,
		"time": time,
		"target_score": target_score,
		"is_trial": is_trial,
		"sky_seed": sky_seed,
		"players": players_data,
		"ships": ships_data,
		"ports": ports_data,
		"port_sites": port_sites_data,
		"porters": porters_data,
		"farm_carts": farm_carts_data,
		"fellings": fellings.duplicate(),
		"site_carts": site_carts_data,
		"worksites": worksites_data,
		"soldiers": soldiers_data,
		"storms": storms_data,
		"wind": wind.to_dict(),
		"wake_trails": WakeTrail.pack(wake_trails),
		"game_left": game_left,
		"barrels": barrels_data,
		"marmosets": marmosets_data,
		"wrecks": wrecks_data,
		"relic": {} if relic == null else relic.to_dict(),
		"whales": whales_data,
		"shoals": shoals_data,
		"derelicts": derelicts_data,
		"voyages": voyages_data,
	}


static func from_dict(data: Dictionary) -> PlayerView:
	var view := PlayerView.new()
	view.player_id = data["player_id"]
	view.time = data["time"]
	view.target_score = data["target_score"]
	view.is_trial = data["is_trial"]
	view.sky_seed = data["sky_seed"]
	for player_data: Dictionary in data["players"]:
		var player: Player = Player.from_dict(player_data)
		view.players[player.id] = player
	for ship_data: Dictionary in data["ships"]:
		var ship: Ship = Ship.from_dict(ship_data)
		view.ships[ship.id] = ship
	for port_data: Dictionary in data["ports"]:
		var port: Port = Port.from_dict(port_data)
		if port.owner_id == view.player_id:
			port.happiness = view.players[view.player_id].happiness
		view.ports[port.id] = port
	for site_data: Dictionary in data["port_sites"]:
		var site: PortSite = PortSite.from_dict(site_data)
		view.port_sites[site.id] = site
	for porters_data: Dictionary in data["porters"]:
		var pair: Porters = Porters.from_dict(porters_data)
		view.porters[pair.id] = pair
	for cart_data: Dictionary in data["site_carts"]:
		var cart: SiteCart = SiteCart.from_dict(cart_data)
		view.site_carts[cart.id] = cart
	for site_data: Dictionary in data["worksites"]:
		var site: Worksite = Worksite.from_dict(site_data)
		view.worksites[site.id] = site
	view.fellings.assign(data["fellings"])
	for cart_data: Dictionary in data["farm_carts"]:
		var cart: FarmCart = FarmCart.from_dict(cart_data)
		view.farm_carts[cart.id] = cart
	for soldiers_data: Dictionary in data["soldiers"]:
		var unit: Soldiers = Soldiers.from_dict(soldiers_data)
		view.soldiers[unit.id] = unit
	for storm_data: Dictionary in data["storms"]:
		var storm: Storm = Storm.from_dict(storm_data)
		view.storms[storm.id] = storm
	view.wind = Wind.from_dict(data["wind"] as Dictionary)
	view.wake_trails = WakeTrail.unpack(data["wake_trails"] as PackedByteArray)
	view.game_left.assign(data["game_left"] as Dictionary)
	for barrel_data: Dictionary in data["barrels"]:
		var barrel: PowderBarrel = PowderBarrel.from_dict(barrel_data)
		view.barrels[barrel.id] = barrel
	for marmoset_data: Dictionary in data["marmosets"]:
		var marmoset: Marmoset = Marmoset.from_dict(marmoset_data)
		view.marmosets[marmoset.id] = marmoset
	for derelict_data: Dictionary in data["derelicts"]:
		var derelict: Derelict = Derelict.from_dict(derelict_data)
		view.derelicts[derelict.id] = derelict
	for shoal_data: Dictionary in data["shoals"]:
		var shoal: FishShoal = FishShoal.from_dict(shoal_data)
		view.shoals[shoal.id] = shoal
	for whale_data: Dictionary in data["whales"]:
		var whale: Whale = Whale.from_dict(whale_data)
		view.whales[whale.id] = whale
	if not (data["relic"] as Dictionary).is_empty():
		view.relic = Relic.from_dict(data["relic"] as Dictionary)
	for wreck_data: Dictionary in data["wrecks"]:
		var wreck: Wreck = Wreck.from_dict(wreck_data)
		view.wrecks[wreck.owner_id] = wreck
	for voyage_data: Dictionary in data["voyages"]:
		var voyage: Voyage = Voyage.from_dict(voyage_data)
		view.voyages[voyage.ship.id] = voyage
	return view


## Réglages de cette partie, pour afficher les bonnes durées et limites.
func balance() -> Balance:
	var rules: Balance = Balance.trial() if is_trial else Balance.new()
	rules.skills[player_id] = players[player_id].skills
	rules.factions[player_id] = players[player_id].faction
	return rules


## Un navire peut n'avoir aucun joueur : voir `Neutral`.
func faction_of(owner_id: int) -> int:
	return Neutral.faction_of(owner_id, players)


## Ceux que le joueur commande : pas un navire marchand.
func own_ships() -> Array[Ship]:
	var own: Array[Ship] = []
	for ship: Ship in ships.values():
		if ship.owner_id == player_id and not ship.is_trader:
			own.append(ship)
	return own


## Navires du joueur, y compris ceux en Europe, sans ses barques de pêche.
func fleet_size() -> int:
	var ships_counted: Array[Ship] = own_ships().filter(
		func(ship: Ship) -> bool: return not ship.is_fishing_boat()
	)
	return ships_counted.size() + voyages.size()


## Places prises dans la limite de flotte, constructions comprises.
func fleet_places_used() -> int:
	var building: Array[Port] = own_ports().filter(
		func(port: Port) -> bool: return port.is_building()
	)
	return fleet_size() + building.size()


func has_fleet_room() -> bool:
	return fleet_places_used() < players[player_id].max_ships


## Porteurs, charrettes des exploitations et charrettes de chantier.
func carts() -> Array[Cart]:
	var all: Array[Cart] = []
	all.assign(porters.values() + farm_carts.values() + site_carts.values())
	return all


func site_carts_of(port_id: int) -> Array[SiteCart]:
	return site_carts.values().filter(
		func(cart: SiteCart) -> bool: return cart.port_id == port_id
	)


## Travaux de ce port, les plus anciens d'abord.
func worksites_of(port_id: int) -> Array[Worksite]:
	return worksites.values().filter(
		func(site: Worksite) -> bool: return site.port_id == port_id
	)


## Charrette du gisement que ce port exploite, si elle est visible, ou null.
func farm_cart_for(port: Port, goods: int) -> FarmCart:
	for cart: FarmCart in farm_carts.values():
		if (
			cart.port_id == port.id and cart.goods == goods and cart.building == Building.NONE
		):
			return cart
	return null


## Sa charrette de la scierie ou de la cabane bâtie à cette place, ou null.
func farm_cart_at(place: Vector2) -> FarmCart:
	for cart: FarmCart in farm_carts.values():
		if cart.owner_id == player_id and cart.building != Building.NONE and cart.place.is_equal_approx(place):
			return cart
	return null


## Porteurs qui servent ce bâtiment du port, s'ils sont visibles, ou null.
func porters_for(port: Port, building: int) -> Porters:
	for pair: Porters in porters.values():
		if pair.port_id == port.id and pair.building == building:
			return pair
	return null


## L'unité à bord de ce navire, ou null.
func soldiers_aboard(ship_id: int) -> Soldiers:
	for unit: Soldiers in soldiers.values():
		if unit.ship_id == ship_id:
			return unit
	return null


## Le port du joueur le plus proche de ce point, ou null.
func nearest_own_port(place: Vector2) -> Port:
	var nearest: Port = null
	for port: Port in own_ports():
		if nearest == null or (
			port.position.distance_to(place) < nearest.position.distance_to(place)
		):
			nearest = port
	return nearest


## Ceux de sa troupe qu'aucune exploitation n'occupe.
func free_marmosets() -> int:
	return players[player_id].troop.idle(farm_carts, player_id)


func own_ports() -> Array[Port]:
	var own: Array[Port] = []
	for port: Port in ports.values():
		if port.owner_id == player_id:
			own.append(port)
	return own
