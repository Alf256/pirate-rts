class_name DesertersSystem
extends GameSystem
## Déserteurs : de temps en temps, une unité spéciale française ou espagnole rejoint
## gratuitement un pirate qui a la compétence, dans son premier port. Elle garde sa tenue et
## son arme. Sans place dans l'armée, elle attend.

## Envoyé au joueur qu'ils rejoignent.
const JOINED: StringName = &"deserters_joined"

const ORIGINS: Array[int] = [Faction.FRENCH, Faction.SPANISH]
## Autour du port, là où l'on cherche une place à terre.
const REACH: float = 40.0
## Absorbe les arrondis du compte à rebours.
const TIME_MARGIN: float = 0.001


## Le temps ne court qu'une fois la compétence acquise.
func tick(state: Match, delta: float) -> void:
	for player: Player in state.players.values():
		if state.balance.skill_bonus(player.id, &"deserters") == 0:
			player.deserters_wait = state.balance.deserters_delay
			continue
		player.deserters_wait = maxf(player.deserters_wait - delta, 0.0)
		if player.deserters_wait <= TIME_MARGIN and SoldiersSystem.has_room(state, player.id):
			_join(state, player)


func _join(state: Match, player: Player) -> void:
	state.land.set_obstacles(LandNavigation.obstacles_of(state))
	for port: Port in state.ports_of(player.id):
		var place: Vector2 = state.land.nearest_walkable(port.position, REACH)
		if place == LandNavigation.NOWHERE:
			continue
		var origin: int = ORIGINS.pick_random()
		var unit: Soldiers = state.add_soldiers(
			player.id, place, SoldiersWeapon.special_of(origin)
		)
		unit.faction = origin
		# Niveau 2.
		unit.gain_experience(state.balance, state.balance.soldiers_level_experience[0])
		player.deserters_wait = state.balance.deserters_delay
		state.emit_event(MatchEvent.create(JOINED, {
			"faction": origin, "weapon": unit.weapon, "count": unit.count,
		}), [player.id])
		return
