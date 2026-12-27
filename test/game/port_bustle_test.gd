extends GdUnitTestSuite
## Un port s'anime de niveau en niveau, sans que personne ne traverse rien ni personne.

const PORT: PackedScene = preload("res://game/ports/port_node.tscn")
const FACTIONS: Array[int] = [Faction.FRENCH, Faction.SPANISH, Faction.PIRATE]
const STEP: float = 0.2
## Deux minutes : chaque porteur a fait plusieurs tours.
const WATCHED: int = 600
## Le corps d'un passant, sans ses bras, comme dans `building_life_test.gd`.
const HEIGHT: float = 2.9 * ModelScale.TOWNSFOLK
const GIRTH: float = 0.07 * HEIGHT
const ANKLE: float = 0.28 * HEIGHT
const BROW: float = 0.9 * HEIGHT


func after_test() -> void:
	DayLight.lamps = 0.0
	DayLight.is_rest = false


func test_each_level_brings_more_people_porters_and_trades() -> void:
	for faction: int in FACTIONS:
		var people: int = 0
		var porters: int = 0
		var roles: int = 0
		for level: int in range(1, Balance.MAX_LEVEL + 1):
			var figures: Array[MeshInstance3D] = _figures_in(_port_of(faction, level))
			var trades: Dictionary[String, bool] = {}
			for figure: MeshInstance3D in figures:
				trades[_role_of(figure)] = true
			var dockers: int = figures.filter(
				func(figure: MeshInstance3D) -> bool: return _role_of(figure) == "docker"
			).size()
			assert_int(figures.size()).is_greater_equal(people + (1 if level == 1 else 2))
			assert_int(dockers).is_greater(porters)
			assert_int(trades.size()).is_greater_equal(roles)
			people = figures.size()
			porters = dockers
			roles = trades.size()


func test_nobody_walks_through_a_crate_a_wall_or_someone_else() -> void:
	for faction: int in FACTIONS:
		var port: PortNode = _port_of(faction, Balance.MAX_LEVEL)
		var solid: TriangleMesh = _solid_of(port)
		var figures: Array[MeshInstance3D] = _figures_in(port)
		var troubles: Dictionary[String, bool] = {}
		for step: int in WATCHED:
			for life: TownLife in _lives_in(port):
				life._process(STEP)
			for index: int in figures.size():
				var place: Vector3 = figures[index].global_position
				if _is_blocked(place, solid):
					troubles["%s contre un objet en %s" % [figures[index].name, _spot_of(port, place)]] = true
				for other: int in range(index + 1, figures.size()):
					if place.distance_to(figures[other].global_position) < 2.0 * GIRTH:
						troubles["%s et %s en %s" % [
							figures[index].name, figures[other].name, _spot_of(port, place),
						]] = true
		assert_array(troubles.keys()).override_failure_message(
			"Camp %d : %s" % [faction, "\n".join(troubles.keys())]
		).is_empty()


func test_the_newcomers_go_home_at_dusk_and_come_back_at_dawn() -> void:
	for faction: int in FACTIONS:
		var port: PortNode = _port_of(faction, Balance.MAX_LEVEL)
		_wait(port, 10.0)
		DayLight.is_rest = true
		_wait(port, 120.0)
		DayLight.lamps = 1.0
		_wait(port, 1.0)
		for figure: MeshInstance3D in _figures_in(port):
			assert_bool(figure.visible).override_failure_message(
				"Camp %d : %s dehors la nuit" % [faction, figure.name]
			).is_equal(_role_of(figure) == "guard")
		DayLight.is_rest = false
		DayLight.lamps = 0.0
		_wait(port, 120.0)
		for figure: MeshInstance3D in _figures_in(port):
			assert_bool(figure.visible).is_true()


func _port_of(faction: int, level: int) -> PortNode:
	var port: PortNode = auto_free(PORT.instantiate())
	add_child(port)
	port.set_faction(faction)
	port.show_level(level)
	for life: TownLife in _lives_in(port):
		life.set_process(false)
	return port


func _wait(port: PortNode, seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		for life: TownLife in _lives_in(port):
			life._process(STEP)


func _lives_in(port: PortNode) -> Array[TownLife]:
	var lives: Array[TownLife] = []
	lives.assign(port.find_children("*", "TownLife", true, false))
	return lives


func _figures_in(port: PortNode) -> Array[MeshInstance3D]:
	var figures: Array[MeshInstance3D] = []
	for life: TownLife in _lives_in(port):
		for figure: Node in life.get_children():
			if figure is MeshInstance3D:
				figures.append(figure)
	return figures


## Godot numérote ceux qui ont le même métier.
func _role_of(figure: MeshInstance3D) -> String:
	return String(figure.name).rstrip("0123456789")


## Dans la maquette de `tools/models/ports.js`.
func _spot_of(port: PortNode, place: Vector3) -> Vector3:
	return ((port.get_node("Body") as Node3D).to_local(place) / 1.2).snappedf(0.1)


func _solid_of(port: PortNode) -> TriangleMesh:
	var faces := PackedVector3Array()
	for part: MeshInstance3D in port.get_node("Body").find_children("*", "MeshInstance3D", true, false):
		if part.get_parent() is TownLife or part is LanternGlow or part.find_parent("*Gunner*") != null:
			continue
		for corner: Vector3 in part.mesh.get_faces():
			faces.append(part.global_transform * corner)
	var solid := TriangleMesh.new()
	solid.create_from_faces(faces)
	return solid


func _is_blocked(place: Vector3, solid: TriangleMesh) -> bool:
	for side: int in 8:
		var foot: Vector3 = place + Vector3.RIGHT.rotated(Vector3.UP, side * PI / 4.0) * GIRTH
		if not solid.intersect_segment(foot + Vector3.UP * ANKLE, foot + Vector3.UP * BROW).is_empty():
			return true
	return false
