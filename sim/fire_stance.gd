class_name FireStance
extends RefCounted
## Attitude de tir d'un navire : ce qui décide ses canons à tirer.

## Il tire dès qu'une cible hostile ou neutre est à portée.
const FREE: int = 0
## Il attend l'ordre de tir de son joueur.
const ON_COMMAND: int = 1
## Il ne tire jamais, même attaqué.
const HOLD: int = 2

const ALL: Array[int] = [FREE, ON_COMMAND, HOLD]
## Clé de chacune dans un ordre.
const KEYS: Array[String] = ["free", "on_command", "hold"]
const NAMES: Array[String] = ["Feu à volonté", "À mon commandement", "Cessez le feu"]


## Celle qu'il suit vraiment. Sans joueur pour le commander, il tire à volonté ; son réglage
## reste, et son joueur le retrouve en revenant.
static func of(state: Match, ship: Ship) -> int:
	var player: Player = state.players.get(ship.owner_id)
	return FREE if player == null or player.is_absent else ship.fire_stance
