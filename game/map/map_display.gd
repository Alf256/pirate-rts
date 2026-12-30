class_name MapDisplay
extends Node3D
## Affiche la géographie : îles, bord Europe et limites.

## Largeur de la zone sombre au-delà de la carte.
const OUTSIDE_WIDTH: float = 1000.0
const EUROPE_LABEL_SPACING: float = 400.0
const GROUND: ShaderMaterial = preload("res://game/map/island.tres")
## Il lit les mêmes images du paysage.
const REALISTIC_GROUND: Shader = preload("res://game/map/island.gdshader")
const CARTOON_GROUND: Shader = preload("res://game/map/cartoon_ground.gdshader")
const CARTOON_ROCK: Texture2D = preload("res://assets/world/cartoon_rock.webp")
## Terre battue au pied d'un port, puis grève sans mangrove. Terre fertile d'un champ.
const BARE_RADIUS: float = 10.0
const HARBOR_RADIUS: float = 30.0
const FIELD_RADIUS: float = 12.0
const YARD_RADIUS: float = 7.0
## Hauteur de vue au-delà de laquelle l'herbe et les fougères ne se voient plus.
const LOW_PLANTS_ZOOM: float = 70.0
## Au-delà, les arbres ne sont plus que des silhouettes.
const FINE_TREES_ZOOM: float = 48.0
## Au-delà, les arbres disparaissent d'un coup : début d'un essai, ou retour d'un joueur.
const MOST_FALLING: int = 8
## Longueur d'un arbre couché, et plus forte pente qu'il épouse.
const TREE_LENGTH: float = 2.4
const STEEPEST_FALL: float = 0.6
## Du coup de canon à l'impact, à terre.
const FLIGHT: float = 0.55
## Secondes que met le sol à prendre sa nouvelle forme. À la pelle, un peu plus que le temps entre
## deux coups de la règle : il ne s'arrête jamais entre eux.
const DIG_PACE: float = 1.15
const BLOW_PACE: float = 0.12
## Terre remuée au-delà de cette hauteur : les plantes s'y arrachent, dans ce rayon.
const BARE_RISE: float = 0.05
const BARE_ROOM: float = 0.7
## Taille d'un arbre qui repousse, à chaque stade de `RegrowthSystem`.
const GROWTH_SIZES: Dictionary[int, float] = {
	RegrowthSystem.SAPLING: 0.3, RegrowthSystem.YOUNG: 0.6, RegrowthSystem.TREE: 1.0,
}

## Rempli par `show_map`.
var shore: ShoreMap
## Arbres abattus, par leur rang dans la forêt.
var felled: Dictionary[int, bool] = {}
## Places déjà dégagées de leurs plantes, en demi-unités.
var _bared: Dictionary[Vector2i, bool] = {}
var _map: SeaMap
var _ground := LevelledGround.new()
## Sols aplanis pour les bâtiments de chaque port.
var _towns: Dictionary[int, PackedVector2Array] = {}
var _lands: Array[IslandGround] = []
var _cliffs: Array[Cliffs] = []
## Un par bosquet de la forêt, dans le même ordre.
var _forests: Array[Vegetation] = []
var _details := Vector2i(1, 1)

@onready var _islands: Node3D = $Islands
@onready var _cover: GroundCover = $GroundCover
@onready var _europe: Node3D = $Europe
@onready var _europe_band: MeshInstance3D = $Europe/Band
@onready var _europe_label: Label3D = $Europe/Label
@onready var _outside: Node3D = $Outside


func show_map(map: SeaMap) -> void:
	_map = map
	shore = ShoreMap.new(map.bounds)
	GROUND.set_shader(CARTOON_GROUND if ArtStyle.is_cartoon else REALISTIC_GROUND)
	if ArtStyle.is_cartoon:
		GROUND.set_shader_parameter(&"rock", CARTOON_ROCK)
	_paint_landscapes(map)
	for relief: Relief in map.reliefs():
		shore.add_island(relief)
		var land := IslandGround.new(relief, _ground)
		_lands.append(land)
		_islands.add_child(land)
	Vegetation.load_models()
	for relief: Relief in map.reliefs():
		var cliffs := Cliffs.new(relief)
		_cliffs.append(cliffs)
		_islands.add_child(cliffs)
		cliffs.add_child(Vegetation.stand(Cliffs.FALLEN_ROCK, cliffs.fallen_rocks()))
	for grove: Forest.Grove in map.forest().groves:
		var plants := Vegetation.new()
		plants.grow(map.forest(), grove)
		_forests.append(plants)
		_islands.add_child(plants)
	_cover.setup(map, _ground)
	_place_europe(map)
	_place_outside(map.bounds)


func _process(_delta: float) -> void:
	var camera: Camera3D = get_viewport().get_camera_3d()
	if camera == null:
		return
	var details := Vector2i(
		int(camera.size < LOW_PLANTS_ZOOM), int(camera.size < FINE_TREES_ZOOM)
	)
	if details == _details:
		return
	_details = details
	for forest: Vegetation in _forests:
		forest.show_details(details.x == 1, details.y == 1)


## Sans bord Europe ni zone sombre, pour un décor vu jusqu'à l'horizon.
func hide_limits() -> void:
	_europe.hide()
	_outside.hide()


## Hauteur affichée du sol, à appeler après `show_map`.
func ground_height(point: Vector2) -> float:
	return _ground.height_at(point, _map.height_at(point))


## Ce qu'un trou ajoute au sol, ou lui retire, en ce point.
func dug_rise(point: Vector2) -> float:
	return _ground.shaped.rise_at(point)


## Hauteur exacte du sol dessiné, pour ce qui se pose dessus au plus juste : une route, une roue.
func surface_height(point: Vector2) -> float:
	var height: float = Relief.SEABED
	for relief: Relief in _map.reliefs():
		if relief.area().has_point(point):
			height = maxf(height, IslandMesh.height_at(relief, _ground, point))
	return height


## Aplanit le sol sous les bâtiments et les chantiers de ce port, et le rend là où il n'y en
## a plus. `levels` : le sol dont une place prend la hauteur, pour un domaine d'un seul tenant.
## Renvoie les centres des sols qui ont changé.
func level_town(
	port_id: int, places: PackedVector2Array, levels: Dictionary[Vector2, Vector2] = {}
) -> PackedVector2Array:
	var changed: PackedVector2Array = []
	for place: Vector2 in _towns.get(port_id, PackedVector2Array()):
		if place not in places:
			_ground.remove(place)
			changed.append(place)
	for place: Vector2 in places:
		if not _ground.has(place):
			var leader: Vector2 = levels.get(place, place)
			_ground.add(place, _map.port_plan_near(leader).level_at(_map, leader))
			changed.append(place)
	_towns[port_id] = places
	if changed.is_empty():
		return changed
	var area := Rect2(changed[0], Vector2.ZERO)
	for place: Vector2 in changed:
		area = area.expand(place)
		clear_ground(place, LevelledGround.REACH)
		for tree: int in _map.forest().near(place, LevelledGround.REACH):
			var standing: Vector3 = _place_of(tree).origin
			for plants: Vegetation in _forests:
				if plants.settle(tree, standing.y):
					break
	area = area.grow(LevelledGround.REACH)
	_cover.relevel(area)
	for land: IslandGround in _lands:
		land.relevel(area)
	return changed


## Donne sa forme à un carré de terre remuée, en `pace` secondes. Rien ne pousse où elle est à nu.
func shape(patch: Vector2i, heights: PackedByteArray, pace: float = 0.0) -> void:
	_ground.shaped.unpack(patch, heights)
	var area: Rect2 = ShapedGround.area_of(patch)
	for land: IslandGround in _lands:
		land.dig(area, pace)
	for row: int in range(1, ShapedGround.SIDE, 3):
		for column: int in range(1, ShapedGround.SIDE, 3):
			var place: Vector2 = Vector2(patch) * ShapedGround.PATCH + Vector2(column, row) * ShapedGround.CELL
			if absf(dug_rise(place)) > BARE_RISE and not _bared.has(Vector2i((place * 2.0).round())):
				_bared[Vector2i((place * 2.0).round())] = true
				clear_ground(place, BARE_ROOM)
				_cover.clear(place, BARE_ROOM)


## Écarte les plantes. Les arbres restent.
func clear_ground(center: Vector2, radius: float) -> void:
	for plants: Vegetation in _forests:
		plants.clear(center, radius)


## Un bâtiment ou une route occupe maintenant cette place : rien n'y pousse plus, pas même
## l'herbe, et la falaise s'ouvre.
func build_on(center: Vector2, radius: float) -> void:
	clear_ground(center, radius)
	for cliffs: Cliffs in _cliffs:
		cliffs.open(center, radius)
	_cover.clear(center, radius)
	for tree: int in _map.forest().near(center, radius):
		if felled.has(tree):
			_remove_tree(tree, false)


func show_event(event: MatchEvent) -> void:
	if event.type == Woodcutting.FELLED:
		var trees: PackedInt32Array = event.data[Woodcutting.TREES]
		for tree: int in trees:
			felled[tree] = true
			_remove_tree(tree, trees.size() <= MOST_FALLING)
	elif event.type == RegrowthSystem.GROWN:
		var stage: int = event.data[RegrowthSystem.STAGE]
		for tree: int in event.data[Woodcutting.TREES] as PackedInt32Array:
			_grow_tree(tree, stage)
	elif event.type == GroundSystem.STRUCK:
		_show_struck(event)
	elif event.type == GroundSystem.SHAPED:
		_show_shaped(event)


## Un boulet qui vient de partir ne creuse qu'à son arrivée.
func _show_struck(event: MatchEvent) -> void:
	var place: Vector2 = event.data["position"]
	if event.data.has("from"):
		add_child(BallFlight.create(event.data["from"] as Vector2, _on_ground(place), FLIGHT))
	if _map.height_at(place) <= 0.0:
		add_child(ImpactEffect.create_ball(place, false, FLIGHT))
		return
	await get_tree().create_timer(FLIGHT, false).timeout
	add_child(EarthBurst.create(_on_ground(place)))


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(ground_height(place), 0.0)


func _show_shaped(event: MatchEvent) -> void:
	var is_fresh: bool = event.data["is_fresh"]
	var is_dug: bool = event.data["is_dug"]
	if is_fresh and not is_dug:
		await get_tree().create_timer(FLIGHT, false).timeout
	shape(
		event.data["patch"] as Vector2i, event.data["heights"] as PackedByteArray,
		DIG_PACE if is_dug else BLOW_PACE if is_fresh else 0.0
	)
	for tree: int in event.data[Woodcutting.TREES] as PackedInt32Array:
		if not felled.has(tree):
			felled[tree] = true
			_remove_tree(tree, is_fresh)


func _grow_tree(tree: int, stage: int) -> void:
	if stage == RegrowthSystem.TREE:
		felled.erase(tree)
	if not GROWTH_SIZES.has(stage):
		_remove_tree(tree, false)
		return
	var place: Transform3D = _place_of(tree).scaled_local(Vector3.ONE * GROWTH_SIZES[stage])
	for plants: Vegetation in _forests:
		if plants.grow_back(tree, place):
			break


## Place d'un arbre, sur le sol affiché.
func _place_of(tree: int) -> Transform3D:
	var place: Transform3D = _map.forest().place_of(tree)
	var natural: float = _map.height_at(MapSpace.to_map(place.origin))
	place.origin.y += _ground.height_at(MapSpace.to_map(place.origin), natural) - natural
	return place


func _remove_tree(tree: int, is_seen: bool) -> void:
	for plants: Vegetation in _forests:
		if plants.fell(tree, is_seen, _slope_under(tree) if is_seen else 0.0):
			break


## L'arbre qui tombe ou vient de tomber, ou null.
func falling_tree(tree: int) -> FallingTree:
	for plants: Vegetation in _forests:
		var falling: FallingTree = plants.falling(tree)
		if falling != null:
			return falling
	return null


## Pente du sol où il se couchera, en radians. Il ne s'enfonce pas dans l'eau.
func _slope_under(tree: int) -> float:
	var root: Vector3 = _map.forest().place_of(tree).origin
	var foot: Vector2 = MapSpace.to_map(root)
	var tip: Vector2 = foot + MapSpace.to_map(FallingTree.heading(root)) * TREE_LENGTH
	var rise: float = maxf(ground_height(tip), 0.0) - maxf(ground_height(foot), 0.0)
	return clampf(atan2(rise, TREE_LENGTH), -STEEPEST_FALL, STEEPEST_FALL)


## Donne au sol les images du paysage. Les marques entourent les ports et les champs.
func _paint_landscapes(map: SeaMap) -> void:
	var area: Rect2 = shore.area
	var size := Vector2i(area.size / Landscape.PIXEL)
	var marks := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGB8)
	for port: Vector2 in map.all_ports():
		_mark(marks, port, BARE_RADIUS, HARBOR_RADIUS)
	for deposit: Deposit in map.deposits:
		if deposit.goods in Forest.FIELDS:
			_mark(marks, deposit.position, FIELD_RADIUS, 0.0)
		_mark(marks, map.farmhouse_place(deposit), YARD_RADIUS, 0.0)
		if FarmExtension.in_yard(deposit.goods) != FarmExtension.NONE:
			_mark(marks, map.mill_place(deposit), FarmYard.MILL_ROOM, 0.0)
		if map.farm_yard(deposit).has_wheat:
			_mark(marks, map.bakery_place(deposit), FarmYard.BAKERY_ROOM, 0.0)
	GROUND.set_shader_parameter(&"marks", ImageTexture.create_from_image(marks))
	GROUND.set_shader_parameter(
		&"moisture_map", ImageTexture.create_from_image(Landscape.moisture_image(area))
	)
	GROUND.set_shader_parameter(
		&"swamp_map", ImageTexture.create_from_image(Landscape.swamp_image(area))
	)
	GROUND.set_shader_parameter(
		&"map_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)


## Rouge : terre nue dans ce rayon. Vert : grève sans mangrove dans celui-ci.
func _mark(marks: Image, center: Vector2, bare: float, harbor: float) -> void:
	var middle: Vector2 = (center - shore.area.position) / Landscape.PIXEL
	var reach: Vector2 = Vector2.ONE * maxf(bare, harbor) / Landscape.PIXEL
	var pixels := Rect2i(middle - reach, reach * 2.0 + Vector2.ONE).intersection(
		Rect2i(Vector2i.ZERO, marks.get_size())
	)
	for y: int in range(pixels.position.y, pixels.end.y):
		for x: int in range(pixels.position.x, pixels.end.x):
			# Les images se lisent au centre des pixels.
			var point: Vector2 = shore.area.position + (Vector2(x, y) + Vector2(0.5, 0.5)) * Landscape.PIXEL
			var before: Color = marks.get_pixel(x, y)
			var distance: float = point.distance_to(center)
			marks.set_pixel(x, y, Color(
				maxf(before.r, 1.0 - distance / bare),
				before.g if harbor == 0.0 else maxf(
					before.g, smoothstep(harbor, Relief.PORT_RADIUS, distance)
				),
				0.0
			))


func _place_europe(map: SeaMap) -> void:
	var width: float = Balance.new().europe_edge_width
	_europe_band.scale = Vector3(width, 1.0, map.bounds.size.y)
	_europe_band.position = MapSpace.to_scene(
		Vector2(map.europe_edge_x() - width / 2.0, map.bounds.get_center().y)
	) + Vector3.UP * 0.3
	var count: int = floori(map.bounds.size.y / EUROPE_LABEL_SPACING)
	for index: int in count:
		var label: Label3D = _europe_label.duplicate()
		label.visible = true
		label.position = Vector3(
			map.europe_edge_x() - width / 2.0,
			label.position.y,
			map.bounds.position.y + (index + 0.5) * map.bounds.size.y / count
		)
		_europe.add_child(label)


## Quatre bandes sombres autour de la carte.
func _place_outside(bounds: Rect2) -> void:
	var outer: Rect2 = bounds.grow(OUTSIDE_WIDTH)
	var bands: Array[Rect2] = [
		Rect2(outer.position, Vector2(outer.size.x, OUTSIDE_WIDTH)),
		Rect2(outer.position.x, bounds.end.y, outer.size.x, OUTSIDE_WIDTH),
		Rect2(outer.position.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
		Rect2(bounds.end.x, bounds.position.y, OUTSIDE_WIDTH, bounds.size.y),
	]
	for index: int in bands.size():
		var band: MeshInstance3D = _outside.get_child(index)
		band.scale = Vector3(bands[index].size.x, 1.0, bands[index].size.y)
		band.position = MapSpace.to_scene(bands[index].get_center()) + Vector3.UP * 0.2
