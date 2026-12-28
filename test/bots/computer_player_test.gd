extends GdUnitTestSuite
## Les adversaires joués par l'ordinateur, dans une partie d'essai comme celle d'un joueur seul.

const HUMAN: int = 1
const SPANISH: int = 2
const PIRATE: int = 3
const PLAYED_TIME: float = 330.0

var _simulation: Simulation
var _computers: Dictionary[int, ComputerPlayer] = {}


func before_test() -> void:
	var map: SeaMap = CaribbeanMap.create()
	var balance: Balance = Balance.trial()
	_simulation = Simulation.new(MatchConfig.create(
		[Faction.FRENCH, Faction.SPANISH, Faction.PIRATE], map.start_positions,
		balance.target_score, map, map.start_ports
	), balance)
	_computers.clear()
	for player_id: int in [SPANISH, PIRATE]:
		_computers[player_id] = ComputerPlayer.new(_simulation, player_id, balance, map)


## Le joueur ne fait rien : ses adversaires grandissent et viennent se battre.
func test_the_computer_grows_and_comes_to_fight_an_idle_player() -> void:
	var state: Match = _simulation._state
	var attacks: Dictionary[int, bool] = {}
	var slowest: int = 0
	while state.time < PLAYED_TIME:
		for computer: ComputerPlayer in _computers.values():
			var is_thinking: bool = true
			while is_thinking:
				var from: int = Time.get_ticks_usec()
				is_thinking = computer.think()
				var spent: int = Time.get_ticks_usec() - from
				slowest = maxi(slowest, spent)
		_simulation.advance(MatchHost.THINKING_GAP)
		for ship: Ship in state.ships.values():
			if ship.attack_target_id > 0 or ship.boarding_target_id > 0:
				attacks[ship.owner_id] = true
	print("Réflexion la plus longue : %.1f ms" % (slowest / 1000.0))
	for player_id: int in _computers:
		assert_array(_computers[player_id].unexpected_refusals).is_empty()
		assert_int(state.players[player_id].specialty).is_not_equal(Skill.Specialty.NONE)
		assert_bool(attacks.has(player_id)).is_true()
		assert_int(state.fleet_size(player_id)).is_greater(0)
	assert_int(state.players[SPANISH].score).is_greater(0)
