class_name GroundSystem
extends GameSystem
## Le sol garde la trace de la bataille : chaque boulet qui tombe à terre le creuse et brise les
## arbres proches. Un joueur ne connaît le sol remué, et les arbres brisés, que là où il a vu la
## place. Bâtir dessus remet le sol à plat.

## Un boulet va tomber là. Envoyé à ceux qui voient l'endroit.
const STRUCK: StringName = &"ground_struck"
## L'état d'un carré de `ShapedGround`, avec ses arbres brisés. `is_fresh` : un boulet vient de le
## changer, ou une pelle si `is_dug` ; sinon le joueur le découvre.
const SHAPED: StringName = &"ground_shaped"

## Carrés regardés à chaque pas : tous le sont en quelques secondes, sans à-coup.
const LOOKED_AT: int = 12


## Ce qu'un joueur sait d'un carré.
class Known:
	extends RefCounted
	var version: int = 0
	var heights: PackedByteArray
	var trees: PackedInt32Array


var _next: int = 0


## `from` : d'où vient le boulet. `scatter` : il tombe jusqu'à cette distance de `place`. Renvoie
## l'endroit touché.
static func strike(
	state: Match, from: Vector2, place: Vector2, scatter: float = 0.0, power: float = 1.0
) -> Vector2:
	var balance: Balance = state.balance
	place += Vector2.from_angle(state.dice.randf() * TAU) * sqrt(state.dice.randf()) * scatter
	var witnesses: Array[int] = FogOfWar.witnesses(state, [place], [])
	_announce(state, from, place, witnesses)
	if not can_dig(state, place):
		return place
	var changed: Array[Vector2i] = []
	if state.ground.size() < balance.ground_patch_limit:
		changed = state.ground.strike(
			place, from.direction_to(place), balance.ball_hole_radius * pow(power, 0.33),
			balance.ball_hole_depth * power, balance.deepest_hole
		)
	for tree: int in state.map.forest().near(place, balance.ball_tree_reach):
		if state.felled.has(tree):
			continue
		state.felled[tree] = true
		state.shelled[tree] = true
		var patch: Vector2i = ShapedGround.patch_at(state.map.forest().position_of(tree))
		var trees: PackedInt32Array = state.ground_trees.get(patch, PackedInt32Array())
		trees.append(tree)
		state.ground_trees[patch] = trees
		if patch not in changed:
			changed.append(patch)
	_change(state, changed, witnesses)
	return place


## `from` n'y est que pour ceux qui voient aussi le tireur.
static func _announce(
	state: Match, from: Vector2, place: Vector2, witnesses: Array[int]
) -> void:
	var both: Array[int] = witnesses.filter(
		func(player_id: int) -> bool: return FogOfWar.sees(state, player_id, from)
	)
	var blind: Array[int] = witnesses.filter(
		func(player_id: int) -> bool: return player_id not in both
	)
	if not both.is_empty():
		state.emit_event(MatchEvent.create(STRUCK, {"position": place, "from": from}), both)
	if not blind.is_empty():
		state.emit_event(MatchEvent.create(STRUCK, {"position": place}), blind)


## Une unité creuse un peu plus sa tranchée.
static func dig(state: Match, center: Vector2, way: Vector2, depth: float) -> void:
	var side: Vector2 = way.orthogonal() * state.balance.trench_length / 2.0
	dig_line(state, center - side, center + side, way, depth)


static func dig_line(state: Match, from: Vector2, to: Vector2, way: Vector2, depth: float) -> void:
	var balance: Balance = state.balance
	if state.ground.size() < balance.ground_patch_limit:
		_change(state, state.ground.dig(
			from, to, way, balance.trench_radius, depth, balance.trench_deepest
		), FogOfWar.witnesses(state, [(from + to) / 2.0], []), true)


## Redit à un joueur qui revient le sol qu'il connaissait.
static func tell_known(state: Match, player_id: int) -> void:
	var known: Dictionary = state.known_ground.get(player_id, {})
	for patch: Vector2i in known:
		_send(state, patch, known[patch] as Known, player_id, false)


func tick(state: Match, _delta: float) -> void:
	var patches: Array[Vector2i] = state.ground_versions.keys()
	if patches.is_empty():
		return
	var built: PackedVector2Array = RegrowthSystem.built_places(state)
	for index: int in mini(LOOKED_AT, patches.size()):
		_next = (_next + 1) % patches.size()
		var patch: Vector2i = patches[_next]
		var area: Rect2 = ShapedGround.area_of(patch)
		for place: Vector2 in built:
			if place.distance_to(place.clamp(area.position, area.end)) < state.balance.building_radius:
				_change(state, state.ground.flatten(place, state.balance.building_radius), [])
		for player_id: int in state.players:
			var known: Known = state.known_ground.get(player_id, {}).get(patch)
			if (
				(known == null or known.version != state.ground_versions[patch])
				and FogOfWar.sees(state, player_id, area.get_center())
			):
				_tell(state, patch, player_id, false)


## `is_dug` : à la pelle, donc peu à peu.
static func _change(
	state: Match, patches: Array[Vector2i], witnesses: Array[int], is_dug: bool = false
) -> void:
	for patch: Vector2i in patches:
		state.ground_versions[patch] = state.ground_versions.get(patch, 0) + 1
		for player_id: int in witnesses:
			_tell(state, patch, player_id, true, is_dug)


static func _tell(
	state: Match, patch: Vector2i, player_id: int, is_fresh: bool, is_dug: bool = false
) -> void:
	var known := Known.new()
	known.version = state.ground_versions[patch]
	known.heights = state.ground.packed(patch)
	known.trees = state.ground_trees.get(patch, PackedInt32Array())
	if not state.known_ground.has(player_id):
		state.known_ground[player_id] = {}
	state.known_ground[player_id][patch] = known
	_send(state, patch, known, player_id, is_fresh, is_dug)


static func _send(
	state: Match, patch: Vector2i, known: Known, player_id: int, is_fresh: bool, is_dug: bool = false
) -> void:
	state.emit_event(MatchEvent.create(SHAPED, {
		"patch": patch, "heights": known.heights, Woodcutting.TREES: known.trees,
		"is_fresh": is_fresh, "is_dug": is_dug,
	}), [player_id])


## Ni dans l'eau, ni sous un bâtiment ou une route.
static func can_dig(state: Match, place: Vector2) -> bool:
	if state.map.height_at(place) < state.balance.lowest_dug_ground:
		return false
	var room: float = state.balance.building_radius + state.balance.ball_hole_radius
	for built: Vector2 in RegrowthSystem.built_places(state):
		if built.distance_to(place) < room:
			return false
	for port: Port in state.ports.values():
		if port.position.distance_to(place) > state.balance.harvest_range * 2.0:
			continue
		for road: PackedVector2Array in port.roads:
			for index: int in road.size() - 1:
				var nearest: Vector2 = Geometry2D.get_closest_point_to_segment(
					place, road[index], road[index + 1]
				)
				if nearest.distance_to(place) < state.balance.ball_hole_radius * 2.0:
					return false
	return true
