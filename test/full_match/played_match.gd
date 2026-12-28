class_name PlayedMatch
extends GdUnitTestSuite
## Une partie entière à trois, du départ à la victoire, sur la vraie carte. Les
## limites, les scores et les flottes sont vérifiés à chaque pas. Chaque partie a son
## fichier de test : elles sont longues, et GitHub les joue en même temps.

const FRENCH_ID: int = 1
const PIRATE_ID: int = 3
const DECISION_STEPS: int = 20
## Au-delà, la partie est considérée comme bloquée.
## Une partie dure de 2 h à 2 h 45, au hasard des combats ; la CI en joue une heure en 95 secondes.
const TIME_LIMIT: float = 4.0 * 3600.0

var _balance: Balance
var _simulation: Simulation
var _bots: Dictionary[int, ComputerPlayer] = {}
## Nombre d'événements reçus, par type.
var _seen: Dictionary[StringName, int] = {}
var _most_ports: int = 0
var _exports: int = 0
var _launches: int = 0
var _problems: Array[String] = []


func before_test() -> void:
	_balance = Balance.new()
	_seen.clear()
	_problems.clear()
	_most_ports = 0
	_exports = 0
	_launches = 0


func _start() -> void:
	var map: SeaMap = CaribbeanMap.create()
	_simulation = Simulation.new(
		MatchConfig.create(
			[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE],
			map.start_positions,
			_balance.target_score,
			map,
			map.start_ports
		),
		_balance
	)
	_bots.clear()
	for player_id: int in _simulation.player_ids():
		_bots[player_id] = ComputerPlayer.new(_simulation, player_id, _balance, map)


func _play_to_the_end() -> void:
	var state: Match = _simulation._state
	var scores: Dictionary[int, int] = {}
	var building: Dictionary[int, bool] = {}
	var step: int = 0
	while not _simulation.is_over() and state.time < TIME_LIMIT and _problems.is_empty():
		if step % DECISION_STEPS == 0:
			for bot: ComputerPlayer in _bots.values():
				bot.play()
		step += 1
		var abroad: int = state.voyages.size()
		_simulation.advance(Simulation.STEP)
		_exports += maxi(state.voyages.size() - abroad, 0)
		_check_step(state, scores)
		for port: Port in state.ports.values():
			_launches += int(building.get(port.id, false) and not port.is_building())
			building[port.id] = port.is_building()
		_read_events(state)
	assert_array(_problems).is_empty()
	for bot: ComputerPlayer in _bots.values():
		assert_array(bot.unexpected_refusals).is_empty()
	assert_bool(_simulation.is_over()).override_failure_message(
		"Aucun vainqueur : %s" % _summary(state)
	).is_true()
	assert_int(_seen.get(VictorySystem.MATCH_OVER, 0)).is_equal(3)


func _check_step(state: Match, scores: Dictionary[int, int]) -> void:
	for player: Player in state.players.values():
		var ports: int = 0
		var building: int = 0
		for port: Port in state.ports.values():
			if port.owner_id == player.id:
				ports += 1
				building += int(port.is_building())
		_most_ports = maxi(_most_ports, ports)
		for site: PortSite in state.port_sites.values():
			ports += int(site.founder_id == player.id)
		var ships: int = state.fleet_size(player.id)
		if ships + building > player.max_ships:
			_problems.append("Trop de navires : %s" % _summary(state))
		if ports > player.max_ports:
			_problems.append("Trop de ports : %s" % _summary(state))
		if ships == 0:
			_problems.append("Joueur %d sans navire : %s" % [player.id, _summary(state)])
		if player.score < scores.get(player.id, 0):
			_problems.append("Score en baisse : %s" % _summary(state))
		scores[player.id] = player.score


func _read_events(state: Match) -> void:
	for player_id: int in state.players:
		for event: MatchEvent in _simulation.take_events(player_id):
			_seen[event.type] = _seen.get(event.type, 0) + 1
			if event.type == FlagshipSystem.LOST and _bots.has(player_id):
				_bots[player_id].is_reckless = false


func _summary(state: Match) -> String:
	var parts: Array[String] = ["%.1f min" % (state.time / 60.0)]
	for player: Player in state.players.values():
		var ports: int = state.ports.values().filter(
			func(port: Port) -> bool: return port.owner_id == player.id
		).size()
		parts.append("joueur %d : %d pts, %d navires, %d ports" % [
			player.id, player.score, state.fleet_size(player.id), ports
		])
	return " | ".join(parts)


func _report(title: String) -> void:
	print("%s : %s" % [title, _summary(_simulation._state)])
