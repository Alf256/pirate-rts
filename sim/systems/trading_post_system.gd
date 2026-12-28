class_name TradingPostSystem
extends GameSystem
## Le comptoir commercial propose une commande de la métropole. Une fois payée, un navire
## marchand vient d'Europe avec de l'or, le laisse au port, charge et repart. Personne ne
## le commande. S'il coule ou se fait prendre avant le port, la commande est remboursée ;
## après, seul le chargement est perdu. Les points tombent quand il quitte le quai chargé.

const ACCEPT: StringName = &"accept_commission"
const DECLINE: StringName = &"decline_commission"
## Envoyés au propriétaire du port.
const OFFERED: StringName = &"commission_offered"
const DELIVERED: StringName = &"commission_delivered"
const SHIPPED: StringName = &"commission_shipped"
const LOST: StringName = &"commission_lost"

## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## `goods` : ressource de la commande choisie quand il y en a deux. Sans elle, la première.
static func accept_order(port_id: int, goods: int = Goods.NONE) -> Order:
	var order: Order = Order.create(ACCEPT, [], Vector2.ZERO, port_id)
	order.goods = goods
	return order


static func decline_order(port_id: int) -> Order:
	return Order.create(DECLINE, [], Vector2.ZERO, port_id)


## Les pirates n'ont rien à vendre à l'Europe : un comptoir qu'ils prennent reste fermé.
static func is_open(port: Port, faction: int) -> bool:
	return port.has_building(Building.TRADING_POST) and Faction.is_merchant(faction)


## Le port ou le comptoir est perdu : ce qui était mis de côté revient au port, et le navire marchand fait demi-tour avec son or.
static func cancel(state: Match, port: Port) -> void:
	port.other_commission = null
	if port.commission == null:
		return
	Cost.give_back(port, port.commission.payment)
	var ship: Ship = state.ships.get(port.commission.ship_id)
	if ship != null and ship.is_trader:
		ship.trade_port_id = 0
		ship.cancel_orders()
	port.commission = null


func order_types() -> Array[StringName]:
	return [ACCEPT, DECLINE]


func rejection_for(state: Match, player_id: int, order: Order) -> String:
	var port: Port = state.ports.get(order.target_id)
	if port == null or port.owner_id != player_id:
		return "Ce port n'est pas à vous"
	if port.commission == null:
		return "Aucune commande de la métropole dans ce port"
	if port.commission.is_accepted():
		return "Le navire marchand est déjà en route"
	if order.type == DECLINE:
		return ""
	var chosen: Commission = _chosen(port, order)
	if chosen == null:
		return "Cette commande n'est plus proposée"
	return payment_refusal(state.balance, port, chosen)


## La commande que vise cet ordre, ou null.
func _chosen(port: Port, order: Order) -> Commission:
	if order.goods in [Goods.NONE, port.commission.goods]:
		return port.commission
	var other: Commission = port.other_commission
	return other if other != null and other.goods == order.goods else null


## Raison pour laquelle ce port ne peut pas livrer cette commande, ou vide. L'or n'y
## remplace rien.
static func payment_refusal(
	balance: Balance, port: Port, commission: Commission
) -> String:
	var lacking: Dictionary[int, int] = Cost.missing(port, commission.price())
	if not lacking.is_empty():
		return "Il manque %s" % Cost.text(lacking)
	if Sawmill.is_breaking_reserve(balance, port, commission.price()):
		return Sawmill.kept_text(balance)
	return ""


func apply_order(state: Match, _player_id: int, order: Order) -> void:
	var port: Port = state.ports[order.target_id]
	if order.type == DECLINE:
		_close(state, port)
		return
	port.commission = _chosen(port, order)
	port.other_commission = null
	port.last_commission_goods = port.commission.goods
	port.commission.payment = Cost.take(port, port.commission.price())
	var ship: Ship = send_trader(state, port)
	fill(ship, Goods.GOLD, port.commission.gold)
	port.commission.ship_id = ship.id


func tick(state: Match, delta: float) -> void:
	for port: Port in state.ports.values():
		_work(state, port, delta)
	for ship: Ship in state.ships.values():
		if ship.is_trader and not (ship.is_company or ship.is_smuggler or ship.is_treasure):
			_sail(state, ship, delta)


func _work(state: Match, port: Port, delta: float) -> void:
	if not is_open(port, state.players[port.owner_id].faction):
		cancel(state, port)
		port.commission_wait = 0.0
	elif port.commission == null:
		port.commission_wait = maxf(port.commission_wait - delta, 0.0)
		if port.commission_wait <= TIME_MARGIN:
			_offer(state, port)
	elif port.commission.is_accepted() and not _is_trader_coming(state, port.commission):
		var lost: Commission = port.commission
		cancel(state, port)
		_close(state, port)
		_tell(state, port, LOST, lost)


## Faux s'il a coulé, ou s'il a été pris et sert un autre joueur.
func _is_trader_coming(state: Match, commission: Commission) -> bool:
	var ship: Ship = state.ships.get(commission.ship_id)
	return ship != null and ship.is_trader


## Cargaisons de cette ressource que ce port peut réunir à lui seul : son stock plein s'il
## la produit ou peut l'exploiter, sinon ce qu'il en a déjà.
static func supply_of(balance: Balance, port: Port, goods: int) -> int:
	if (
		goods in port.harvestable or goods in port.products() or goods in port.harvests()
	):
		return maxi(port.stockpile_limit(balance), port.stock_of(goods))
	return port.stock_of(goods)


## Une ressource que ce port peut déjà fournir, autre que l'or qui la paie.
## Après un refus, une autre si possible.
func _offer(state: Match, port: Port) -> void:
	var choices: Array[int] = port.offered_goods().filter(func(goods: int) -> bool:
		return goods != Goods.GOLD and (
			supply_of(state.balance, port, goods) >= state.balance.commission_smallest
		)
	)
	var all: Array[int] = choices.duplicate()
	if choices.size() > 1:
		choices.erase(port.last_commission_goods)
	if choices.is_empty():
		return
	port.commission = _draw(state, port, choices)
	port.last_commission_goods = port.commission.goods
	all.erase(port.commission.goods)
	if state.balance.skill_bonus(port.owner_id, &"commission_offers") > 1 and not all.is_empty():
		port.other_commission = _draw(state, port, all)
	_tell(state, port, OFFERED, port.commission)


func _draw(state: Match, port: Port, choices: Array[int]) -> Commission:
	var commission := Commission.new()
	commission.goods = choices.pick_random()
	commission.count = randi_range(
		state.balance.commission_smallest,
		mini(state.balance.commission_largest, supply_of(state.balance, port, commission.goods))
	)
	commission.gold = commission.count + state.balance.trading_post_profit[
		port.building_level(Building.TRADING_POST) - 1
	]
	return commission


## La prochaine commande se fait attendre.
func _close(state: Match, port: Port) -> void:
	port.commission = null
	port.other_commission = null
	port.commission_wait = state.balance.commission_delay


## Un navire marchand part du bord Europe vers ce port, la cale vide.
static func send_trader(state: Match, port: Port) -> Ship:
	var ship: Ship = state.add_ship(
		port.owner_id, VoyageSystem.europe_edge_point(state, port.position.y), PI,
		ShipClass.GALLEON
	)
	ship.is_trader = true
	ship.trade_port_id = port.id
	ship.home_port_id = port.id
	return ship


## Vrai si ce navire marchand est venu pour ce port et son propriétaire.
static func serves(ship: Ship, port: Port) -> bool:
	return (
		ship.is_trader and ship.home_port_id == port.id and ship.owner_id == port.owner_id
	)


## Ce que le propriétaire du port apprend de sa commande, et de quelle colonie elle est.
static func _tell(state: Match, port: Port, type: StringName, commission: Commission) -> void:
	var data: Dictionary = commission.to_dict()
	data["port_name"] = port.port_name
	state.emit_event(MatchEvent.create(type, data), [port.owner_id])


func _sail(state: Match, ship: Ship, delta: float) -> void:
	var port: Port = state.ports.get(ship.trade_port_id)
	if port != null:
		if reaches_port(state, ship, port):
			_trade(state, port, ship)
	elif sails_home(state, ship, delta):
		_reward(state, ship)


## Fait avancer un navire marchand vers ce port. Vrai une fois à quai.
static func reaches_port(state: Match, ship: Ship, port: Port) -> bool:
	if ship.position.distance_to(port.position) <= state.balance.port_loading_range:
		return true
	if not ship.has_destination:
		_head_for(ship, state.navigation.nearest_navigable(port.position))
	return false


## Finit de charger, puis repart et disparaît au bord Europe. Vrai au moment où il quitte
## le quai.
static func sails_home(state: Match, ship: Ship, delta: float) -> bool:
	if ship.quay_time_left > TIME_MARGIN:
		ship.quay_time_left -= delta
		return ship.quay_time_left <= TIME_MARGIN
	if VoyageSystem.is_at_europe_edge(state, ship):
		state.ships.erase(ship.id)
	elif not ship.has_destination:
		_head_for(ship, VoyageSystem.europe_edge_point(state, ship.position.y))
	return false


func _reward(state: Match, ship: Ship) -> void:
	var points: int = state.balance.commission_points + state.balance.commission_extra_points * (
		ship.hold.size() - state.balance.commission_smallest
	) + state.balance.skill_bonus(ship.owner_id, &"points")
	state.add_score(ship.owner_id, points)
	for goods: int in ship.hold:
		QuestSystem.advance(state, ship.owner_id, QuestKind.Goal.EXPORT, goods)
	state.emit_event(MatchEvent.create(
		SHIPPED, {"position": ship.position, "points": points}
	), [ship.owner_id])


static func _head_for(ship: Ship, place: Vector2) -> void:
	ship.has_destination = true
	ship.destination = place


## L'or va au stock, même au-delà de sa limite.
func _trade(state: Match, port: Port, ship: Ship) -> void:
	var done: Commission = port.commission
	for _load: int in done.gold:
		port.add_goods(Goods.GOLD)
	fill(ship, done.goods, done.count)
	ship.trade_port_id = 0
	ship.quay_time_left = state.balance.trader_quay_time
	ship.has_destination = false
	_close(state, port)
	_tell(state, port, DELIVERED, done)


static func fill(ship: Ship, goods: int, count: int) -> void:
	ship.hold.clear()
	for _load: int in count:
		ship.hold.append(goods)
