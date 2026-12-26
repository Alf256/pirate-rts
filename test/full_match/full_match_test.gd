extends PlayedMatch
## Une partie avec des pirates, qui se sert de toutes les règles.


func test_a_full_match_ends_with_a_winner_and_uses_every_mechanic() -> void:
	_start()
	_bots[FRENCH_ID].is_reckless = true
	_play_to_the_end()
	_report("Partie avec pirates")
	assert_int(_seen.get(BoardingSystem.CAPTURED, 0)).is_greater(0)
	assert_int(_seen.get(FlagshipSystem.LOST, 0)).is_greater(0)
	assert_int(_seen.get(FlagshipSystem.REBUILT, 0)).is_greater(0)
	assert_int(_exports).is_greater(0)
	assert_int(_launches).is_greater(0)
	assert_int(_most_ports).is_greater(1)
