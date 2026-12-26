class_name Woodcutting
extends RefCounted
## Un arbre abattu disparaît pour tout le monde ; `RegrowthSystem` le fait repousser. Les
## scieries abattent les leurs, et un chantier ceux de sa place.

## Annonce des arbres abattus, sous la clé `TREES`.
const FELLED: StringName = &"trees_felled"
const TREES: String = "trees"


## Annonce tous les arbres déjà abattus à un joueur qui revient.
static func tell_felled(state: Match, player_id: int) -> void:
	if not state.felled.is_empty():
		_announce(state, PackedInt32Array(state.felled.keys()), [player_id])
		RegrowthSystem.tell_growth(state, player_id)


## `is_for_good` : ces arbres ne repousseront pas.
static func fell(state: Match, trees: PackedInt32Array, is_for_good: bool = false) -> void:
	for tree: int in trees:
		state.felled[tree] = true
	if not is_for_good:
		RegrowthSystem.plan(state, trees)
	_announce(state, trees, state.players.keys())


## Arbres qu'une scierie va déjà abattre.
static func taken_trees(state: Match) -> Dictionary[int, bool]:
	var taken: Dictionary[int, bool] = {}
	for cart: FarmCart in state.farm_carts.values():
		for tree: int in cart.trees:
			taken[tree] = true
	return taken


static func _announce(state: Match, trees: PackedInt32Array, audience: Array[int]) -> void:
	if not trees.is_empty():
		state.emit_event(MatchEvent.create(FELLED, {TREES: trees}), audience)
