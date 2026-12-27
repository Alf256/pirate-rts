class_name RegrowthSystem
extends GameSystem
## Un arbre abattu repousse au même endroit : une pousse, un jeune arbre, puis un arbre
## que l'on peut de nouveau abattre. Tous les joueurs l'apprennent au même moment. Le
## terrain dégagé autour de ce qui est bâti le reste. Autour d'une scierie qui a une pépinière,
## tout repousse plus vite.

## Annonce des arbres qui grandissent, sous les clés `Woodcutting.TREES` et `STAGE`.
const GROWN: StringName = &"trees_grown"
const STAGE: String = "stage"

## Un arbre n'a rien à montrer, puis passe par ces stades.
enum { BARE, SAPLING, YOUNG, TREE }


## À la chute d'un arbre. Le jeu se compte en secondes entières : chaque arbre n'est
## regardé qu'à son échéance, quel que soit leur nombre.
static func plan(state: Match, trees: PackedInt32Array) -> void:
	_wait_growth(state, trees)


## Dit à un joueur qui revient où en sont les arbres abattus.
static func tell_growth(state: Match, player_id: int) -> void:
	for stage: int in [SAPLING, YOUNG]:
		var trees: PackedInt32Array = []
		for tree: int in state.growth:
			if state.growth[tree] == stage:
				trees.append(tree)
		_announce(state, trees, stage, [player_id])


func tick(state: Match, _delta: float) -> void:
	var second: int = floori(state.time)
	if not state.regrowth.has(second):
		return
	var trees: PackedInt32Array = state.regrowth[second]
	state.regrowth.erase(second)
	var most: int = state.balance.tree_regrowth_batch
	if trees.size() > most:
		# Une forêt rasée d'un coup repousse par morceaux.
		_wait(state, trees.slice(most), 1.0)
		trees = trees.slice(0, most)
	_grow(state, trees)


func _grow(state: Match, trees: PackedInt32Array) -> void:
	var balance: Balance = state.balance
	var built: PackedVector2Array = _built_places(state)
	var units: PackedVector2Array = _unit_places(state)
	var by_stage: Dictionary[int, PackedInt32Array] = {
		BARE: PackedInt32Array(), SAPLING: PackedInt32Array(), YOUNG: PackedInt32Array(),
		TREE: PackedInt32Array(),
	}
	var delayed: PackedInt32Array = []
	for tree: int in trees:
		var place: Vector2 = state.map.forest().position_of(tree)
		var stage: int = state.growth.get(tree, BARE)
		if _is_near(place, built, balance.regrowth_clearance):
			if stage != BARE:
				state.growth.erase(tree)
				by_stage[BARE].append(tree)
			delayed.append(tree)
			continue
		if _is_near(place, units, balance.regrowth_unit_clearance):
			_wait(state, [tree], balance.regrowth_retry_time)
			continue
		stage += 1
		by_stage[stage].append(tree)
		if stage == TREE:
			state.growth.erase(tree)
			state.felled.erase(tree)
		else:
			state.growth[tree] = stage
			delayed.append(tree)
	_wait_growth(state, delayed)
	for stage: int in by_stage:
		_announce(state, by_stage[stage], stage, state.players.keys())


## Ports, bâtiments, chantiers et exploitations. Les routes s'ajouteront ici.
static func _built_places(state: Match) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for port: Port in state.ports.values():
		places.append(port.position)
		places.append_array(port.building_places)
		for goods: int in port.opened:
			var deposit: Deposit = state.map.deposit_for(
				port.position, state.balance.harvest_range, goods
			)
			if deposit != null:
				places.append(deposit.position)
	for site: Worksite in state.worksites.values():
		places.append(site.place)
	return places


static func _unit_places(state: Match) -> PackedVector2Array:
	var places: PackedVector2Array = []
	for unit: Soldiers in state.soldiers.values():
		if not unit.is_aboard():
			places.append(unit.position)
	return places


static func _is_near(place: Vector2, others: PackedVector2Array, distance: float) -> bool:
	for other: Vector2 in others:
		if place.distance_squared_to(other) < distance * distance:
			return true
	return false


## Jusqu'au prochain stade de ces arbres. Entre deux pépinières, la meilleure compte.
static func _wait_growth(state: Match, trees: PackedInt32Array) -> void:
	var balance: Balance = state.balance
	var nurseries: PackedVector3Array = _nurseries(state)
	var by_level: Dictionary[int, PackedInt32Array] = {}
	for tree: int in trees:
		var place: Vector2 = state.map.forest().position_of(tree)
		var level: int = 0
		for nursery: Vector3 in nurseries:
			if place.distance_to(Vector2(nursery.x, nursery.y)) <= balance.sawmill_reach:
				level = maxi(level, int(nursery.z))
		var alike: PackedInt32Array = by_level.get(level, PackedInt32Array())
		alike.append(tree)
		by_level[level] = alike
	for level: int in by_level:
		_wait(
			state, by_level[level],
			balance.tree_regrowth_time / TREE / (1.0 + balance.nursery_speed_at(level))
		)


## Place des scieries qui ont une pépinière, x et y, puis le niveau de celle-ci.
static func _nurseries(state: Match) -> PackedVector3Array:
	var found: PackedVector3Array = []
	for port: Port in state.ports.values():
		for index: int in port.buildings.size():
			if port.building_nurseries[index] > 0:
				var place: Vector2 = port.building_places[index]
				found.append(Vector3(place.x, place.y, port.building_nurseries[index]))
	return found


static func _wait(state: Match, trees: PackedInt32Array, delay: float) -> void:
	if trees.is_empty():
		return
	var due: int = maxi(roundi(state.time + delay), floori(state.time) + 1)
	var waiting: PackedInt32Array = state.regrowth.get(due, PackedInt32Array())
	waiting.append_array(trees)
	state.regrowth[due] = waiting


static func _announce(
	state: Match, trees: PackedInt32Array, stage: int, audience: Array[int]
) -> void:
	if not trees.is_empty():
		state.emit_event(
			MatchEvent.create(GROWN, {Woodcutting.TREES: trees, STAGE: stage}), audience
		)
