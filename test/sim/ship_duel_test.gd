extends GdUnitTestSuite
## Combats à un contre un entre les navires des trois camps.

const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func test_no_side_wins_every_duel() -> void:
	var balance := Balance.new()
	balance.ship_vision = 5000.0  # Le brouillard est testé à part.
	for first: int in FACTIONS.size():
		for second: int in range(first + 1, FACTIONS.size()):
			var pair: Array[int] = [FACTIONS[first], FACTIONS[second]]
			var wins: Dictionary[int, int] = Duel.fight_all(pair[0], pair[1], balance)
			print("Duels %s contre %s : %d à %d" % [
				ShipType.NAMES[ShipType.of_faction(pair[0])],
				ShipType.NAMES[ShipType.of_faction(pair[1])], wins[pair[0]], wins[pair[1]],
			])
			assert_int(wins[pair[0]]).is_greater(0)
			assert_int(wins[pair[1]]).is_greater(0)
