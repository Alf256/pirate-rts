extends GdUnitTestSuite
## Chaque bâtiment a sa scène : ses gens y travaillent sans traverser un mur ni un objet, et
## quittent l'atelier que le joueur arrête.

const PORT: PackedScene = preload("res://game/ports/port_node.tscn")
const STEP: float = 0.25
## Un aller et retour du plus long chemin.
const WATCHED: int = 100
## Une minute de crépuscule, et le pas le long d'un chemin, en unités du modèle.
const DUSK: int = 240
const STRIDE: float = 0.15
## Encombrement d'un passant, de la cheville au front, en tailles d'homme.
const GIRTH: float = 0.12
const ANKLE: float = 0.3
const BROW: float = 0.9
const HEIGHT: float = 2.9
## Encombrement d'une poule, au-dessus du sol, en unités de modèle.
const HEN_GIRTH: float = 0.05
const HEN_BACK: Vector2 = Vector2(0.06, 0.14)
## Le fût que roule le tonnelier, devant lui.
const BARREL_REACH: float = 0.6
const BARREL_HEIGHT: float = 0.17

var _displays: Dictionary[int, PortDisplay] = {}


func after_test() -> void:
	_displays.clear()
	DayLight.lamps = 0.0
	DayLight.is_rest = false


func test_nobody_walks_through_a_wall_or_a_crate() -> void:
	DayLight.lamps = 1.0
	for home: Home in _homes():
		var model: Node3D = _home_added(home.scenes[0], home)
		var solids: Array[TriangleMesh] = _solids_of(home)
		var life: TownLife = TownLife.animate(model, home.faction, ModelScale.BUILDING)
		life.set_process(false)
		var blocked: Dictionary[String, bool] = {}
		for step: int in WATCHED:
			life._process(STEP)
			for figure: Node in life.get_children():
				if figure is MeshInstance3D and _is_blocked(figure as MeshInstance3D, solids):
					blocked[figure.name] = true
		assert_array(blocked.keys()).override_failure_message(
			"%s : %s" % [home.title, ", ".join(blocked.keys())]
		).is_empty()


## Le chemin de chacun vers sa porte, de place en place.
func test_nobody_walks_home_through_a_wall() -> void:
	for home: Home in _homes():
		var model: Node3D = _home_added(home.scenes[0], home)
		var solids: Array[TriangleMesh] = _solids_of(home)
		var life: TownLife = TownLife.animate(model, home.faction, ModelScale.BUILDING)
		life.set_process(false)
		var blocked: Dictionary[String, bool] = {}
		for person: RefCounted in _everyone_in(life):
			var trip: HomeTrip = person.trip
			if trip == null:
				continue
			var figure: MeshInstance3D = person.figure
			figure.set_instance_shader_parameter(&"carry", 0.0)
			for step: int in ceili(trip.length / STRIDE):
				figure.position = trip._at(step * STRIDE)
				if _is_blocked(figure, solids):
					blocked[figure.name] = true
		assert_array(blocked.keys()).override_failure_message(
			"%s : %s. Modèle changé ? Relancez tools/ways_home.gd (tools/models/README.md)" % [
				home.title, ", ".join(blocked.keys())
			]
		).is_empty()


func test_people_go_home_at_dusk_and_come_back_at_dawn() -> void:
	for building: int in _buildings():
		var faction: int = _builders_of(building)[0]
		var life: TownLife = TownLife.animate(
			_model_of(building, faction), faction, ModelScale.BUILDING
		)
		life.set_process(false)
		var by_day: int = _people_in(life)
		DayLight.is_rest = true
		life._process(0.1)
		assert_int(_people_in(life)).override_failure_message(
			"%s : quelqu'un disparaît d'un coup" % Building.NAMES[building]
		).is_equal(by_day)
		DayLight.lamps = 1.0
		for step: int in DUSK:
			life._process(STEP)
		for figure: Node in life.get_children():
			if building != Building.TAVERN and figure is MeshInstance3D and (figure as Node3D).visible:
				assert_bool(_stays_out(figure.name)).override_failure_message(
					"%s : %s reste dehors" % [Building.NAMES[building], figure.name]
				).is_true()
		DayLight.is_rest = false
		DayLight.lamps = 0.0
		for step: int in DUSK:
			life._process(STEP)
		assert_int(_people_in(life)).is_equal(by_day)
		for person: TownLife.Stander in life._standers:
			assert_bool(person.trip == null or not person.trip.is_away()).is_true()


## Celui qui arrive en pleine nuit ne voit personne rentrer.
func test_a_town_first_seen_at_night_is_already_home() -> void:
	DayLight.is_rest = true
	var life: TownLife = TownLife.animate(
		_model_of(Building.CLOTH_WORKSHOP, Faction.FRENCH), Faction.FRENCH, ModelScale.BUILDING
	)
	for person: RefCounted in _everyone_in(life):
		assert_bool(person.trip == null or not person.figure.visible).is_true()


## Les poules vont au hasard : aucun point de leur terrain ne doit toucher un mur.
func test_a_hen_can_go_anywhere_in_its_pen() -> void:
	for home: Home in _homes():
		var model: Node3D = _home_added(home.scenes[0], home)
		var pen := PackedVector2Array()
		var height: float = 0.0
		for corner: Node3D in model.find_children("pen_hen_*", "Node3D", true, false):
			pen.append(Vector2(corner.position.x, corner.position.z))
			height = corner.position.y
		if pen.is_empty():
			continue
		assert_int(Geometry2D.convex_hull(pen).size() - 1).override_failure_message(
			"%s : terrain non convexe" % home.title
		).is_equal(pen.size())
		var solids: Array[TriangleMesh] = _solids_of(home)
		var blocked: PackedVector2Array = []
		for column: int in range(-80, 81):
			for row: int in range(-80, 81):
				var place := Vector2(column, row) * 0.05
				if Geometry2D.is_point_in_polygon(place, pen):
					var foot := Vector3(place.x, height, place.y)
					if _is_crossed(_hen_at(foot, Vector3.RIGHT) + _hen_at(foot, Vector3.BACK), solids):
						blocked.append(place)
		assert_array(Array(blocked)).override_failure_message("%s : %s" % [home.title, blocked]).is_empty()


func test_everyone_stands_on_the_ground() -> void:
	DayLight.lamps = 1.0
	for home: Home in _homes():
		var model: Node3D = _home_added(home.scenes[0], home)
		var solids: Array[TriangleMesh] = _solids_of(home)
		var life: TownLife = TownLife.animate(model, home.faction, ModelScale.BUILDING)
		life.set_process(false)
		for step: int in WATCHED:
			life._process(STEP)
			for figure: Node in life.get_children():
				if figure is MeshInstance3D and (figure as Node3D).position.y > 0.1:
					assert_float(_drop_under(figure as Node3D, solids)).override_failure_message(
						"%s : %s" % [home.title, figure.name]
					).is_less(0.1)


func test_a_sawmill_turns_its_wheel_and_nobody_is_in_the_way() -> void:
	for faction: int in FactionModels.SAWMILLS:
		var model: Node3D = auto_free(FactionModels.create(FactionModels.SAWMILLS[faction]))
		add_child(model)
		var solid := TriangleMesh.new()
		var faces := PackedVector3Array()
		for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			faces.append_array(part.transform * part.mesh.get_faces())
		solid.create_from_faces(faces)
		var life: TownLife = TownLife.animate(model, faction, ModelScale.BUILDING)
		life.set_process(false)
		assert_int(_people_in(life)).is_greater_equal(2)
		var wheel: Node3D = life._wheels[0]
		var before: Basis = wheel.basis
		for step: int in WATCHED:
			life._process(STEP)
			for figure: Node in life.get_children():
				if figure is MeshInstance3D:
					assert_bool(_is_blocked(figure as MeshInstance3D, [solid])).override_failure_message(
						"camp %d : %s" % [faction, figure.name]
					).is_false()
		assert_bool(wheel.basis.is_equal_approx(before)).is_false()


func test_every_building_has_its_own_scene() -> void:
	for building: int in _buildings():
		for faction: int in _builders_of(building):
			var model: Node3D = _model_of(building, faction)
			var life: TownLife = TownLife.animate(model, faction, ModelScale.BUILDING)
			assert_int(_people_in(life)).override_failure_message(
				"%s, camp %d" % [Building.NAMES[building], faction]
			).is_greater_equal(2)


## Une tournée, un porteur ou une ronde : une cour ne reste jamais figée.
func test_someone_walks_in_every_yard() -> void:
	for home: Home in _homes():
		var model: Node3D = _home_added(home.scenes[0], home)
		var life: TownLife = TownLife.animate(model, home.faction, ModelScale.BUILDING)
		life.set_process(false)
		var starts: Dictionary[Node3D, Vector3] = {}
		for figure: Node in life.get_children():
			if figure is MeshInstance3D and not figure.name.begins_with(TownLife.HEN):
				starts[figure as Node3D] = (figure as Node3D).position
		var farthest: float = 0.0
		for step: int in WATCHED:
			life._process(STEP)
			for figure: Node3D in starts:
				farthest = maxf(farthest, figure.position.distance_to(starts[figure]))
		assert_float(farthest).override_failure_message(home.title).is_greater(0.4)


func test_a_stopped_workshop_is_empty_until_it_works_again() -> void:
	var state := Match.new(Balance.new(), 1000)
	state.add_player(1, Faction.FRENCH)
	state.add_player(2, Faction.SPANISH)
	var port: Port = state.add_port(1, Vector2.ZERO)
	port.add_building(Building.DISTILLERY, Vector2(15, 0))
	port.add_building(Building.WAREHOUSE, Vector2(0, 15))
	var own: PortNode = _shown_to(1, state, port)
	assert_array(_who_lives(own)).is_equal([true, true])
	port.paused_products = [Goods.RUM]
	assert_array(_who_lives(_shown_to(1, state, port))).is_equal([false, true])
	# Un adversaire n'en sait rien.
	assert_array(_who_lives(_shown_to(2, state, port))).is_equal([true, true])
	port.paused_products = []
	assert_array(_who_lives(_shown_to(1, state, port))).is_equal([true, true])


func test_a_captured_building_keeps_its_own_people() -> void:
	for faction: int in [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]:
		var state := Match.new(Balance.new(), 1000)
		state.add_player(1, faction)
		var port: Port = state.add_port(1, Vector2.ZERO)
		for building: int in _buildings():
			# Les ailes n'ont qu'une place.
			port.add_building(building, (
				PortExtension.place_of(state.map, port.position, building)
				if building in PortWing.PIECES else Vector2(15 * building + 15, 0)
			))
		_displays.clear()
		var node: PortNode = _shown_to(1, state, port)
		assert_int(node.building_count()).is_equal(_buildings().size())
		for index: int in node.building_count():
			var life: TownLife = node.model_at(index).find_children("*", "TownLife", true, false)[0]
			assert_int(_people_in(life)).is_greater_equal(2)


func test_the_tavern_fills_up_at_night() -> void:
	var model: Node3D = _model_of(Building.TAVERN, Faction.PIRATE)
	var life: TownLife = TownLife.animate(model, Faction.PIRATE, ModelScale.BUILDING)
	var by_day: int = _people_in(life)
	DayLight.lamps = 1.0
	life._process(STEP)
	assert_int(_people_in(life)).is_greater(by_day)


func test_recruits_raise_their_arms_together() -> void:
	var model: Node3D = _model_of(Building.FORT, Faction.FRENCH)
	var life: TownLife = TownLife.animate(model, Faction.FRENCH, ModelScale.BUILDING)
	var squad: Array[Node] = life.find_children("musketeer*", "", true, false)
	assert_int(squad.size()).is_equal(3)
	var highest: float = 0.0
	for step: int in roundi(TownLife.DRILL / STEP):
		life._process(STEP)
		var aims: Array = squad.map(func(recruit: MeshInstance3D) -> float:
			return recruit.get_instance_shader_parameter(&"aim"))
		assert_float(aims.max()).is_equal(aims.min())
		highest = maxf(highest, aims.max())
	assert_float(highest).is_equal(1.0)


## Un bâtiment et ce que ses niveaux y ajoutent, ou une maison d'exploitation et ses
## dépendances. Les gens sont dans la première scène.
class Home:
	var title: String
	var faction: int
	var scenes: Array[PackedScene] = []
	## L'aile de port que ce bâtiment est, ou null.
	var wing: PortWing


func _homes() -> Array[Home]:
	var homes: Array[Home] = []
	for building: int in _buildings():
		for faction: int in _builders_of(building):
			var home := Home.new()
			home.title = "%s, camp %d" % [Building.NAMES[building], faction]
			home.faction = faction
			home.scenes.append(FactionModels.building_scene(building, faction))
			if FactionModels.UPGRADES.has(building):
				for level: int in range(2, Balance.MAX_LEVEL + 1):
					home.scenes.append(FactionModels.upgrade_scene(building, level, faction))
			if Building.is_exploitation(building):
				home.scenes.append(ReserveModels.scene(faction, Building.HARVESTS[building], building))
			if building == Building.SAWMILL:
				# Le plus grand logis prend la place de tous les autres.
				home.scenes.append(FarmhouseModels.sawyer_scene(faction, Balance.MAX_LEVEL))
			if PortWing.PIECES.has(building):
				homes.append_array(_wings_like(home, building))
			else:
				homes.append(home)
	for faction: int in FarmhouseModels.HOUSES:
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			for goods: int in [Goods.FOOD, Goods.STONE, Goods.FURS]:
				var home := Home.new()
				home.title = "maison %d, camp %d, ressource %d" % [level, faction, goods]
				home.faction = faction
				home.scenes.append(FarmhouseModels.house_scene(faction, level, goods))
				home.scenes.append(FarmhouseModels.trade_scene(goods, level))
				home.scenes.append(ReserveModels.scene(faction, goods))
				homes.append(home)
	return homes


## Une aile sur une côte droite, avec chaque visage de son quai ouvert.
func _wings_like(home: Home, building: int) -> Array[Home]:
	var homes: Array[Home] = []
	for face: int in PortWing.FACES:
		var other := Home.new()
		other.title = "%s, quai %s" % [home.title, WingModel.FACES[face]]
		other.faction = home.faction
		other.scenes = home.scenes
		other.wing = PortWing.create(
			Waterfront.create(SeaMap.open_sea(), Vector2.ZERO), building, 1,
			PortWing.ORDERS[building][face] as Array, 1.0
		)
		other.wing.face = face
		homes.append(other)
	return homes


func _home_added(scene: PackedScene, home: Home) -> Node3D:
	var model: Node3D = _added(scene)
	if home.wing != null:
		model.scale = Vector3.ONE * ModelScale.BUILDING
		WingModel.follow(model, model.global_transform, home.wing)
		WingFloor.lay(model, home.wing, home.faction)
	return model


## La maison d'une exploitation a ses propres modèles, un par niveau.
static func _buildings() -> Array[int]:
	return Building.NAMES.keys().filter(
		func(building: int) -> bool: return building != Building.HOUSE
	)


func _builders_of(building: int) -> Array[int]:
	if Building.UNIQUE.has(building):
		return [Building.UNIQUE[building]]
	if building == Building.TAVERN:
		return [Faction.PIRATE]
	return [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]


func _model_of(building: int, faction: int) -> Node3D:
	return _added(FactionModels.building_scene(building, faction))


func _added(scene: PackedScene) -> Node3D:
	var model: Node3D = auto_free(FactionModels.create(scene))
	add_child(model)
	return model


func _solids_of(home: Home) -> Array[TriangleMesh]:
	var solids: Array[TriangleMesh] = []
	for source: PackedScene in home.scenes:
		var scene: Node3D = _home_added(source, home)
		var into: Transform3D = scene.global_transform.affine_inverse()
		var faces := PackedVector3Array()
		for part: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
			faces.append_array(into * part.global_transform * part.mesh.get_faces())
		var solid := TriangleMesh.new()
		solid.create_from_faces(faces)
		solids.append(solid)
	return solids


func _is_blocked(figure: MeshInstance3D, solids: Array[TriangleMesh]) -> bool:
	var size: float = HEIGHT * figure.scale.x
	var segments: Array[Array] = []
	if figure.name.begins_with(TownLife.HEN):
		return _is_crossed(_hen_at(figure.position, figure.basis.x.normalized()), solids)
	for side: int in 8:
		var foot: Vector3 = figure.position + Vector3.RIGHT.rotated(Vector3.UP, side * PI / 4.0) * GIRTH * size
		segments.append([foot + Vector3.UP * ANKLE * size, foot + Vector3.UP * BROW * size])
	if figure.name.begins_with("cooper") and figure.get_instance_shader_parameter(&"carry") > 0.5:
		var middle: Vector3 = figure.position + Vector3.UP * BARREL_HEIGHT * size
		segments.append([middle, middle + figure.basis.x.normalized() * BARREL_REACH * size])
	return _is_crossed(segments, solids)


func _hen_at(foot: Vector3, way: Vector3) -> Array[Array]:
	var segments: Array[Array] = []
	for side: Vector3 in [-way * HEN_GIRTH, way * HEN_GIRTH]:
		segments.append([foot + side + Vector3.UP * HEN_BACK.x, foot + side + Vector3.UP * HEN_BACK.y])
	return segments


func _is_crossed(segments: Array[Array], solids: Array[TriangleMesh]) -> bool:
	return segments.any(func(ends: Array) -> bool:
		return solids.any(func(solid: TriangleMesh) -> bool:
			return not solid.intersect_segment(ends[0], ends[1]).is_empty()))


func _drop_under(figure: Node3D, solids: Array[TriangleMesh]) -> float:
	var from: Vector3 = figure.position + Vector3.UP * 0.15
	var hit: Dictionary = solids[0].intersect_ray(from, Vector3.DOWN)
	return INF if hit.is_empty() else absf((hit["position"] as Vector3).y - figure.position.y)


static func _everyone_in(life: TownLife) -> Array[RefCounted]:
	var people: Array[RefCounted] = []
	people.append_array(life._walkers)
	people.append_array(life._rounders)
	people.append_array(life._standers)
	return people


static func _stays_out(figure: String) -> bool:
	return ["guard", "hen", "musketeer", "pikeman"].any(func(role: String) -> bool:
		return figure.begins_with(role))


func _people_in(life: TownLife) -> int:
	return life.get_children().filter(func(child: Node) -> bool:
		return child is MeshInstance3D and (child as MeshInstance3D).visible).size()


func _shown_to(player_id: int, state: Match, port: Port) -> PortNode:
	if not _displays.has(player_id):
		_displays[player_id] = auto_free(PortDisplay.new())
		add_child(_displays[player_id])
		_displays[player_id].setup(state.map, func(_place: Vector2) -> float: return 0.0)
	_displays[player_id].show_view(PlayerView.capture(state, player_id))
	return _displays[player_id].node_for(port.id)


## Pour chaque bâtiment du port, vrai si ses gens se voient.
func _who_lives(node: PortNode) -> Array[bool]:
	var lives: Array[bool] = []
	for index: int in node.building_count():
		var life: TownLife = node.model_at(index).find_children("*", "TownLife", true, false)[0]
		life._process(0.0)
		lives.append(life.visible)
	return lives
