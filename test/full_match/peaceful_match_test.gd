extends PlayedMatch
## Une partie où personne ne peut attaquer.


## Sans dégâts, personne ne peut rien prendre : les marchands seuls font le rythme.
## La durée est affichée, pas imposée : un réglage de Balance ne doit rien casser.
func test_a_match_without_attacks_ends_and_its_length_is_measured() -> void:
	_balance.wide_shot_damage = 0.0
	_balance.port_cannon_damage = 0.0
	_start()
	_bots.erase(PIRATE_ID)
	_play_to_the_end()
	_report("Partie sans attaque")
	assert_int(_seen.get(BoardingSystem.CAPTURED, 0)).is_equal(0)
