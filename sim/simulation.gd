class_name Simulation
extends RefCounted
## Point d'entrée unique des règles, pour l'hôte comme pour les tests :
## soumettre un ordre, avancer le temps, lire la vue et les événements.

const STEP: float = 1.0 / 20.0

var _state: Match
var _systems: Array[GameSystem]
var _handlers: Dictionary[StringName, GameSystem] = {}
var _pending: float = 0.0


func _init(config: MatchConfig, balance: Balance = Balance.new()) -> void:
	_state = Match.new(balance, config.target_score, config.map)
	_systems = SystemRegistry.create_all()
	for system: GameSystem in _systems:
		for type: StringName in system.order_types():
			assert(not _handlers.has(type), "Ordre déclaré deux fois : %s" % type)
			_handlers[type] = system
	for system: GameSystem in _systems:
		system.setup(_state, config)


## Renvoie "" si l'ordre est accepté, sinon la raison du refus.
func submit(player_id: int, order: Order) -> String:
	if _state.is_over:
		return "La partie est terminée"
	if order == null or not _handlers.has(order.type):
		return "Ordre inconnu"
	if not _state.players.has(player_id):
		return "Joueur inconnu"
	for ship_id: int in order.ship_ids:
		if not _state.ships.has(ship_id) or _state.ships[ship_id].owner_id != player_id:
			return "Ce navire n'est pas à vous"
		if _state.ships[ship_id].is_trader:
			return "Un navire marchand ne suit que les ordres de la métropole"
		if _state.ships[ship_id].launching != null:
			return "Ce navire n'est pas encore à l'eau"
	# Même réponse que pour un navire disparu : un refus ne doit rien révéler.
	var target: Ship = _state.ships.get(order.target_id)
	if target != null and not FogOfWar.sees_ship(_state, player_id, target):
		return "Cible introuvable"
	var handler: GameSystem = _handlers[order.type]
	var rejection: String = handler.rejection_for(_state, player_id, order)
	if rejection.is_empty():
		for ship_id: int in order.ship_ids:
			_state.ships[ship_id].last_order_time = _state.time
		handler.apply_order(_state, player_id, order)
	return rejection


## Les navires et les soldats d'un joueur absent s'arrêtent. Ils se défendent toujours seuls.
func set_absent(player_id: int, absent: bool) -> void:
	_state.players[player_id].is_absent = absent
	if not absent:
		WoodcuttingSystem.tell_felled(_state, player_id)
	else:
		for ship: Ship in _state.ships.values():
			if ship.owner_id == player_id:
				ship.cancel_orders()
				ship.stop_charging()
				ship.last_order_time = -INF
		for unit: Soldiers in _state.soldiers.values():
			if unit.owner_id == player_id:
				unit.stop()


## Avance par pas fixes et garde le reste pour l'appel suivant.
## Renvoie le nombre de pas effectués, 0 une fois la partie terminée.
func advance(seconds: float) -> int:
	_pending += seconds
	# La marge évite qu'un arrondi fasse perdre un pas.
	var steps: int = floori(_pending / STEP + 0.0001)
	_pending = maxf(_pending - steps * STEP, 0.0)
	for step: int in steps:
		if _state.is_over:
			return step
		_state.time += STEP
		for system: GameSystem in _systems:
			system.tick(_state, STEP)
	return steps


func is_over() -> bool:
	return _state.is_over


func player_ids() -> Array[int]:
	return _state.players.keys()


func view_for(player_id: int) -> PlayerView:
	return PlayerView.capture(_state, player_id)


func take_events(player_id: int) -> Array[MatchEvent]:
	return _state.take_events(player_id)
