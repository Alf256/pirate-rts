class_name WorksiteSystem
extends GameSystem
## Les charrettes de chantier d'un port portent aux travaux les ressources de leur prix, une
## par voyage, par la route. Un chantier avance avec ce qui est arrivé : sans livraison, il
## attend. Plusieurs chantiers se partagent les charrettes, chacun la sienne d'abord. Chez les
## Indigènes, ils se partagent aussi les ouistitis libres de la troupe.


## Lance ces travaux et les paie, ou seulement ce que le port en a s'il bâtit à crédit. Ce qu'un
## camp paie en or voyage en or.
static func start(state: Match, port: Port, site: Worksite, cost: Dictionary[int, int]) -> void:
	site.id = state.new_id()
	site.owner_id = port.owner_id
	site.port_id = port.id
	site.price = Cost.settled(state.balance, port, cost).duplicate()
	var advance: Dictionary[int, int] = Credit.advance_of(port, site.price)
	site.owed = Cost.missing(port, site.price)
	Cost.take(port, advance)
	# Le bonheur ne se porte pas en charrette.
	for _unit: int in advance.get(Goods.HAPPINESS, 0):
		site.bring(Goods.HAPPINESS)
	state.worksites[site.id] = site


## Abandonne les travaux en cours à cette place. Le port garde ce qui n'était pas arrivé.
static func abandon(state: Match, port: Port, place: Vector2) -> void:
	for site: Worksite in state.worksites_of(port):
		if not site.place.is_equal_approx(place):
			continue
		var left: Dictionary[int, int] = site.deliverable()
		for goods: int in left:
			for _unit: int in left[goods]:
				port.add_goods(goods)
		for cart: SiteCart in state.site_carts.values():
			if cart.site_id == site.id:
				cart.carried = Goods.NONE
		state.worksites.erase(site.id)


## Travaux de ce genre qui viennent de finir. Ils quittent la partie : à l'appelant de leur
## donner leur effet.
static func finish(state: Match, kind: Worksite.Kind) -> Array[Worksite]:
	var finished: Array[Worksite] = state.worksites.values().filter(
		func(site: Worksite) -> bool: return site.kind == kind and site.is_done()
	)
	for site: Worksite in finished:
		state.worksites.erase(site.id)
	return finished


## Vrai si des travaux sont déjà en cours à cette place. `sites` : ceux du port.
static func is_under_way(sites: Array[Worksite], place: Vector2) -> bool:
	return sites.any(
		func(site: Worksite) -> bool: return site.place.is_equal_approx(place)
	)


## Une exploitation n'a que des travaux à la fois : sa maison, sa réserve ou son moulin.
static func is_farm_under_way(sites: Array[Worksite], goods: int) -> bool:
	return sites.any(func(site: Worksite) -> bool: return site.goods == goods)


func tick(state: Match, delta: float) -> void:
	for cart: SiteCart in state.site_carts.values():
		var port: Port = state.ports.get(cart.port_id)
		if port == null or port.owner_id != cart.owner_id:
			state.site_carts.erase(cart.id)
	for port: Port in state.ports.values():
		for site: Worksite in state.worksites_of(port):
			if not site.owed.is_empty():
				Credit.collect(state.balance, port, site)
		var carts: Array[SiteCart] = state.site_carts_of(port)
		while carts.size() < port.max_site_carts(state.balance):
			carts.append(_hire(state, port))
		port.cart_wait = maxf(port.cart_wait - delta, 0.0)
		for cart: SiteCart in carts:
			_drive(state, port, cart, delta)
			if cart.step == SiteCart.Step.HOME and not cart.is_fleeing() and port.cart_wait == 0.0:
				_send(state, port, cart, carts)
	for player: Player in state.players.values():
		if player.faction == Faction.ISLANDER:
			_share_marmosets(state, player)
	for site: Worksite in state.worksites.values():
		site.work(delta)


## Ceux qui attendent une livraison laissent les leurs aux autres.
func _share_marmosets(state: Match, player: Player) -> void:
	var sites: Array[Worksite] = state.worksites.values().filter(
		func(site: Worksite) -> bool: return site.owner_id == player.id
	)
	var busy: int = sites.filter(func(site: Worksite) -> bool: return site.has_work()).size()
	var free: int = player.troop.idle(state.farm_carts, player.id)
	for site: Worksite in sites:
		site.pace = Troop.pace(state.balance, free / float(maxi(busy, 1)))


func _hire(state: Match, port: Port) -> SiteCart:
	var cart := SiteCart.new()
	cart.id = state.new_id()
	cart.owner_id = port.owner_id
	cart.port_id = port.id
	cart.position = port.position
	state.site_carts[cart.id] = cart
	return cart


## Charge cette charrette pour les travaux que le moins de charrettes servent, les plus
## anciens d'abord.
func _send(state: Match, port: Port, cart: SiteCart, carts: Array[SiteCart]) -> void:
	var chosen: Worksite = null
	var cargo: int = Goods.NONE
	var fewest: int = carts.size()
	for site: Worksite in state.worksites_of(port):
		var left: Dictionary[int, int] = site.deliverable()
		var busy: int = 0
		for other: SiteCart in carts:
			if other.site_id == site.id and other.carried != Goods.NONE:
				busy += 1
				left[other.carried] -= 1
		var wanted: Array = left.keys().filter(func(goods: int) -> bool: return left[goods] > 0)
		if not wanted.is_empty() and busy < fewest:
			fewest = busy
			chosen = site
			cargo = wanted[0]
	if chosen == null:
		return
	port.cart_wait = state.balance.cart_departure_gap
	cart.road = port.road_to(chosen.road_end)
	if cart.road.is_empty():
		# Travaux au dépôt même, ou à une place imposée où aucun chemin ne mène.
		chosen.bring(cargo)
		return
	cart.site_id = chosen.id
	cart.place = chosen.road_end
	cart.carried = cargo
	cart.walked = 0.0
	cart.step = SiteCart.Step.OUT
	cart.position = cart.road[0]


func _drive(state: Match, port: Port, cart: SiteCart, delta: float) -> void:
	cart.shelter_time = maxf(cart.shelter_time - delta, 0.0)
	if cart.step == SiteCart.Step.HOME:
		return
	var road: PackedVector2Array = port.road_to(cart.place)
	if not road.is_empty():
		cart.road = road
	var length: float = RoadSystem.length_of(cart.road)
	var pace: float = state.balance.cart_speed_of(cart.owner_id) * delta
	var site: Worksite = state.worksites.get(cart.site_id)
	if cart.step == SiteCart.Step.OUT:
		cart.walked = minf(cart.walked + pace, length)
		if site == null:
			cart.step = SiteCart.Step.BACK
		elif cart.walked == length:
			site.bring(cart.carried)
			cart.carried = Goods.NONE
			cart.step = SiteCart.Step.BACK
	else:
		if cart.is_fleeing():
			pace = state.balance.cart_flee_speed * delta
		cart.walked = clampf(cart.walked - pace, 0.0, length)
		if cart.walked == 0.0:
			cart.carried = Goods.NONE
			cart.site_id = 0
			cart.step = SiteCart.Step.HOME
	cart.position = RoadSystem.point_at(cart.road, cart.walked)
