class_name PortNode
extends Node3D
## Port aux couleurs de sa civilisation. Son propriétaire y lit la fin du navire en
## construction ; le stock se lit dans `PortMenu`.

## Du sol au sommet de la plus haute tour, dans le jeu.
const MODEL_HEIGHT: float = 8.4
const CANNON_COLOR: Color = Color(1.0, 0.35, 0.25, 0.6)
const HULL_BAR_SCENE: PackedScene = preload("res://game/ships/hull_bar.tscn")
## Hauteur de la barre de solidité au-dessus du sol, et du bâtiment qu'elle surmonte.
const BAR_HEIGHT: float = 9.0
const BUILDING_HEIGHT: float = 5.0
## Bords du modèle du port, qu'une aile remplace.
const LEFT_EDGE: String = "edge_left"
const RIGHT_EDGE: String = "edge_right"
## Logis du scieur, ajouté au modèle de la scierie.
const RESERVE: String = "Reserve"
const WATER_SAW: String = "WaterSaw"
const NURSERY: String = "Nursery"
const SCHOOL: String = "School"
const CARPENTRY: String = "Carpentry"
const FENCE: String = "Fence"
const WIDE_FENCE: String = "WideFence"
const TRAILS: String = "Trails"
const SAWYER: String = "Sawyer"
const GRAND_FORT: String = "GrandFort"
## Les caisses du stock sur le ponton d'un village, en deux files. Il est plus bas qu'un quai.
const PIER_START := Vector3(2.0, 1.37, 0.52)
const PIER_STEP: float = 1.35
## Où danser quand le village n'a pas de place sèche autour de lui.
const PIER_END := Vector3(8.0, 1.0, 0.0)
const REPAIR_COLOR: Color = Color(0.55, 1.0, 0.55, 0.6)

var _balance := Balance.new()
## Camp dont il prend l'allure : voir `FactionLook`.
## Où sont les extensions de chaque scierie ou cabane de pêcheur, par son rang.
var _domains: Dictionary[int, FarmDomain] = {}
## Rang de la scierie dont une autre clôture remplace la sienne, ou -1.
var _covered_fence: int = -1
var _faction: int
## Vrai pour El pueblo : ni bord à remplacer par une aile, ni détail de niveau.
var _is_village: bool = false
## Dans l'ordre où ils ont été bâtis.
var _buildings: Array[int] = []
var _models: Array[Node3D] = []
## Les gens de chaque bâtiment, dans le même ordre.
var _lives: Array[TownLife] = []
var _places: PackedVector2Array = []
## Barre de chaque bâtiment déjà abîmé, par son rang.
var _bars: Dictionary[int, HullBar] = {}
## Niveaux déjà montrés, dans le même ordre, puis celui du port.
var _model_levels: Array[int] = []
var _port_level: int = 1
## Sa portée de tir intéresse le joueur, et il a au moins un canon.
var _is_range_shown: bool = false
var _has_guns: bool = false
var _ground: Callable
## Chantier de chaque bâtiment en travaux, et ce qui s'y bâtit.
var _sites: Dictionary[int, Node3D] = {}
var _site_buildings: Dictionary[int, int] = {}
## Stade de chaque chantier, comme dans `ConstructionStage`.
var _stages: Dictionary[int, int] = {}
## Ailes du port, par bâtiment.
var _wings: Dictionary[int, PortWing] = {}
## Enceinte du Fort, ou null, et ce qu'elle montre : le stade ou le niveau du Fort, puis ses ailes.
var _walls: MeshInstance3D
var _walls_shown: Array = []
## Navire en construction, ou null.
var _slip: ShipSlip
## Places bâties quand la cale a été posée.
var _slip_town: PackedVector2Array = []
## Feu de son phare, ou null.
var _beacon: Beacon
## Voyageur qui attend sur le quai une réponse à sa quête, ou null.
var _traveller: Traveller
## Fête du village, ou null.
var _feast: Feast

@onready var _body: Node3D = $Body
@onready var _crates: Array[Node] = $Body/Crates.get_children()
@onready var _signs: Node3D = $Signs
@onready var _level_label: Label3D = $Signs/LevelLabel
@onready var _build_label: Label3D = $Signs/BuildLabel
@onready var _capture_label: Label3D = $CaptureLabel
@onready var _ring: Node3D = $SelectionRing
@onready var _gun_arcs: GunArcs = $GunArcs
@onready var _repair_ring: RangeRing = $RepairRing


func _ready() -> void:
	_body.scale = Vector3.ONE * ModelScale.PORT
	SignScale.follow(self, [_level_label, _build_label, _capture_label], MODEL_HEIGHT)
	_repair_ring.show_range(_balance.port_repair_range, REPAIR_COLOR)


## Le menu du port, quand il est ouvert, dit déjà tout cela.
func show_signs(is_shown: bool) -> void:
	_signs.visible = is_shown


## Le danger d'un port ennemi se voit toujours ; les portées de ses propres
## ports, seulement quand ils sont sélectionnés.
func set_enemy(is_enemy: bool) -> void:
	_is_range_shown = is_enemy
	_show_ranges()


## L'arc où tire chacun de ses canons. Sans canon, un port ne tire pas.
func show_guns(guns: Array[PortGun]) -> void:
	_has_guns = not guns.is_empty()
	_gun_arcs.show_guns(guns, _balance, _ground, CANNON_COLOR)
	_show_ranges()


func set_faction(faction: int) -> void:
	_faction = FactionLook.of(faction)
	_is_village = faction == Faction.ISLANDER
	var model: Node3D = FactionModels.create(FactionModels.port_scene(faction))
	_body.add_child(model)
	if _is_village:
		for index: int in _crates.size():
			(_crates[index] as Node3D).position = PIER_START * Vector3(
				1.0, 1.0, 1.0 if index % 2 else -1.0
			) + Vector3.RIGHT * PIER_STEP * index
	TownLife.animate(model, faction, ModelScale.PORT)
	LanternGlow.light(model, ModelScale.PORT)
	NightLamp.hang(model)


func _own_faction() -> int:
	return Faction.ISLANDER if _is_village else _faction


func show_traveller(is_waiting: bool) -> void:
	if is_waiting and _traveller == null:
		_traveller = Traveller.new(_own_faction())
		_body.add_child(_traveller)
	elif not is_waiting and _traveller != null:
		_traveller.leave()
		_traveller = null


func is_feast_shown() -> bool:
	return _feast != null


## `place` : sur la carte. `Vector2.INF` : faute de terrain, elle se tient au bout du ponton.
func show_feast(is_feasting: bool, place: Vector2 = Vector2.INF) -> void:
	if is_feasting and _feast == null:
		_feast = Feast.new()
		if place == Vector2.INF:
			_feast.position = PIER_END
			_body.add_child(_feast)
		else:
			add_child(_feast)
			_feast.global_position = (
				MapSpace.to_scene(place) + Vector3.UP * (_ground.call(place) as float)
			)
	elif not is_feasting and _feast != null:
		_feast.queue_free()
		_feast = null


func building_count() -> int:
	return _buildings.size()


func building_places() -> PackedVector2Array:
	return _places


## `place` : point de la carte. `wing` : l'aile du port que ce bâtiment devient, ou null.
func add_building(building: int, place: Vector2, yaw: float, wing: PortWing = null) -> void:
	if _is_village:
		# L'entrepôt d'un port pris se pose à terre, à la place de l'aile.
		wing = null
	# Le grenier d'un village pris garde son allure : l'autre est une aile de quai.
	var is_granary: bool = building == Building.WAREHOUSE and wing == null
	var model: Node3D = FactionModels.create(
		FactionModels.sawmill_at(_own_faction(), place) if building == Building.SAWMILL
		else FactionModels.building_scene(
			building, Faction.ISLANDER if is_granary else _own_faction()
		)
	)
	_add_to_town(model, place, yaw, wing)
	PortCannon.mount(model, _faction)
	if wing != null:
		_wings[building] = wing
		(_body.find_child(RIGHT_EDGE if wing.side > 0 else LEFT_EDGE, true, false) as Node3D).hide()
	# Un bâtiment unique ou une taverne pris gardent leurs gens, comme leur allure.
	var people: int = Building.style_of(building, _faction)
	_lives.append(TownLife.animate(model, people, ModelScale.BUILDING))
	LanternGlow.light(model, ModelScale.BUILDING)
	# Un phare n'a que son feu : sans huile, il doit rester dans le noir.
	if not Building.is_lighthouse(building):
		NightLamp.hang(model)
	if building == Building.TAVERN:
		var roof: Vector3 = Perches.summit_of(FactionModels.building_scene(building, _faction))
		Mascot.perch_on(model, roof, ModelScale.BUILDING, 1)
	if Building.is_lighthouse(building):
		if _faction == Faction.PIRATE or building == Building.WRECKERS_LIGHT:
			_beacon = Beacon.light(model, ModelScale.BUILDING)
		else:
			_beacon = Beacon.light_tower(model, ModelScale.BUILDING)
		# Seul celui des naufrageurs ralentit les navires dans son cercle.
		if building == Building.WRECKERS_LIGHT:
			_beacon.show_range(_balance.wreckers_light_range[0])
		_show_ranges()
	_buildings.append(building)
	_models.append(model)
	_places.append(place)
	_model_levels.append(1)
	if building == Building.SAWMILL:
		_show_sawyer(model, 1)


## Chaque niveau au-dessus du premier ajoute un détail au modèle.
func show_building_level(index: int, level: int) -> void:
	if _buildings[index] != Building.SAWMILL:
		_add_details(_models[index], _buildings[index], _model_levels[index], level)
	elif level > _model_levels[index]:
		_show_sawyer(_models[index], level)
	_model_levels[index] = maxi(_model_levels[index], level)
	if _buildings[index] == Building.WRECKERS_LIGHT:
		_beacon.show_range(_balance.wreckers_light_range[level - 1])


## La réserve d'une scierie ou d'une cabane de pêcheur, qui grandit avec son niveau.
func show_reserve(index: int, level: int) -> void:
	if _is_new_annex(index, RESERVE, level):
		_add_annex(index, RESERVE, level, ReserveModels.create(
			_own_faction(), Building.HARVESTS[_buildings[index]], level, _buildings[index]
		), FarmExtension.RESERVE)


## Le domaine d'une scierie ou d'une cabane de pêcheur : à montrer avant ses extensions. Une seule
## clôture entoure la scierie et tout ce que le joueur a posé autour. `roads` : celles qui la
## traversent.
func show_domain(index: int, domain: FarmDomain, roads: Array[PackedVector2Array]) -> void:
	_domains[index] = domain
	if _is_village:
		return
	_show_trails(_models[index], domain)
	if not domain.is_fenced():
		return
	_enclose(_models[index], domain, roads)
	cover_fence(_covered_fence)


## La clôture de ce bâtiment s'efface le temps de placer une extension. -1 : toutes reviennent.
func cover_fence(index: int) -> void:
	_covered_fence = index
	for other: int in _models.size():
		for title: String in [FENCE, WIDE_FENCE, TRAILS]:
			if _models[other].has_node(title):
				(_models[other].get_node(title) as Node3D).visible = other != index


## Les chemins de terre jusqu'à ses extensions.
func _show_trails(model: Node3D, domain: FarmDomain) -> void:
	var trails: FarmTrails = model.get_node_or_null(TRAILS)
	if trails == null:
		trails = FarmTrails.new()
		trails.name = TRAILS
		model.add_child(trails)
		trails.top_level = true
		trails.global_transform = Transform3D.IDENTITY
	trails.show_trails(domain, FarmTrails.home_of(domain, model.rotation.y, _faction), _ground)


func _enclose(model: Node3D, domain: FarmDomain, roads: Array[PackedVector2Array]) -> void:
	var wide: FarmFence = model.get_node_or_null(WIDE_FENCE)
	if domain.spots.is_empty():
		if wide != null:
			model.remove_child(wide)
			wide.queue_free()
		if not model.has_node(FENCE):
			var fence: Node3D = FactionModels.create(FarmhouseModels.SAWMILL_FENCE)
			fence.name = FENCE
			model.add_child(fence)
		return
	if model.has_node(FENCE):
		var narrow: Node = model.get_node(FENCE)
		model.remove_child(narrow)
		narrow.queue_free()
	if wide == null:
		wide = FarmFence.new()
		wide.name = WIDE_FENCE
		model.add_child(wide)
		wide.top_level = true
		wide.global_transform = Transform3D.IDENTITY
	wide.show_around(domain.outline(), domain.ways() + roads, _ground)


## La scie à eau et la pépinière d'une scierie, un modèle par niveau.
func show_sawmill_extensions(index: int, saw_level: int, nursery_level: int) -> void:
	if _buildings[index] != Building.SAWMILL:
		return
	if _is_new_annex(index, WATER_SAW, saw_level):
		var saw: Node3D = FactionModels.create(FarmhouseModels.water_saw_scene(_faction, saw_level))
		_add_annex(index, WATER_SAW, saw_level, saw, FarmExtension.WATER_SAW)
		TownLife.animate(saw, _faction, ModelScale.BUILDING)
	if _is_new_annex(index, NURSERY, nursery_level):
		_add_annex(index, NURSERY, nursery_level, FactionModels.create(
			FarmhouseModels.nursery_scene(_faction, nursery_level)
		), FarmExtension.NURSERY)


## L'école des mousses d'une cabane de pêcheur, un modèle par niveau.
func show_school(index: int, level: int) -> void:
	if _buildings[index] != Building.FISHING_HUT:
		return
	if _is_new_annex(index, SCHOOL, level):
		var school: Node3D = FactionModels.create(FarmhouseModels.school_scene(level))
		_add_annex(index, SCHOOL, level, school, FarmExtension.SCHOOL)
		TownLife.animate(school, _faction, ModelScale.BUILDING)


## La charpenterie fine d'une scierie, un modèle par niveau.
func show_carpentry(index: int, level: int) -> void:
	if _buildings[index] != Building.SAWMILL:
		return
	if _is_new_annex(index, CARPENTRY, level):
		var carpentry: Node3D = FactionModels.create(FarmhouseModels.carpentry_scene(level))
		_add_annex(index, CARPENTRY, level, carpentry, FarmExtension.CARPENTRY)
		TownLife.animate(carpentry, _faction, ModelScale.BUILDING)


func _is_new_annex(index: int, title: String, level: int) -> bool:
	return level > 0 and not _models[index].has_node("%s%d" % [title, level])


## L'annexe d'un bâtiment remplace celle du niveau d'avant.
func _add_annex(
	index: int, title: String, level: int, annex: Node3D, extension: int = FarmExtension.NONE
) -> void:
	for old: Node in _models[index].get_children():
		if old.name.begins_with(title):
			old.queue_free()
	annex.name = "%s%d" % [title, level]
	_models[index].add_child(annex)
	_seat(annex, index, extension, _own_faction())


## Une extension se dresse là où le joueur l'a posée.
## `faction` : celle dont ce modèle a l'allure.
func _seat(model: Node3D, index: int, extension: int, faction: int) -> void:
	if not _domains.has(index) or not _domains[index].has(extension):
		return
	var spot: ExtensionSpot = _domains[index].spot_of(extension)
	ExtensionModels.seat(
		model, ExtensionModels.scene(
			extension, faction, Building.HARVESTS[_buildings[index]], _buildings[index]
		), MapSpace.to_scene(spot.place) + Vector3.UP * maxf(_ground.call(spot.place) as float, 0.0),
		ExtensionModels.yaw_of(extension, Vector2.ZERO, _models[index].rotation.y, spot.turn)
	)


## Le port devenu Fort s'entoure de murs, dès ses travaux. Ils suivent ses ailes, présentes ou non.
func show_walls(plan: PortPlan) -> void:
	var level: int = _fort_level()
	var wings: Array[PortWing] = []
	for building: int in PortWing.PIECES:
		if building in _buildings or building in _site_buildings.values():
			wings.append(plan.wings[building])
	var shown: Array = [level] + wings
	if shown == _walls_shown:
		return
	_walls_shown = shown
	if _walls != null:
		remove_child(_walls)
		_walls.queue_free()
		_walls = null
	if level >= 0:
		_walls = FortWalls.create(plan, wings, _faction, level, _body.global_position.y)
		add_child(_walls)
		_walls.global_transform = _walls.transform
		LanternGlow.light(_walls, PortWing.METRE)


## Celui du Fort, 0 quand ses murs montent, -1 sans Fort ou au début de ses travaux.
func _fort_level() -> int:
	var index: int = _buildings.find(Building.FORT)
	if index >= 0:
		return _model_levels[index]
	var site: Variant = _site_buildings.find_key(Building.FORT)
	if site == null:
		return -1
	return 0 if (_stages.get(site, 1) as int) >= FortWalls.LOW_STAGE else -1


## Le Fort s'agrandit quand son joueur acquiert la compétence.
func show_grand_fort() -> void:
	var fort: Node3D = building_model(Building.FORT)
	if fort == null or fort.has_node(GRAND_FORT):
		return
	var batteries: Node3D = FactionModels.create(FactionModels.grand_fort_scene(_faction))
	batteries.name = GRAND_FORT
	fort.add_child(batteries)
	PortCannon.mount(batteries, _faction)


## Un phare éteint n'a plus ni flammes ni éclat.
func show_light_out(is_out: bool) -> void:
	if _beacon != null:
		_beacon.show_out(is_out)


## Un atelier que le joueur a arrêté n'a plus d'ouvriers.
func show_stopped(index: int, is_stopped: bool) -> void:
	_lives[index].show_stopped(is_stopped)


## `ratio` : part de solidité restante. Un bâtiment intact n'a pas de barre.
func show_solidity(index: int, ratio: float) -> void:
	if ratio < 1.0 and not _bars.has(index):
		var holder := Node3D.new()
		add_child(holder)
		holder.global_position = _models[index].global_position
		var bar: HullBar = HULL_BAR_SCENE.instantiate()
		bar.position.y = BAR_HEIGHT
		holder.add_child(bar)
		SignScale.follow(holder, [bar], BUILDING_HEIGHT)
		_bars[index] = bar
	if _bars.has(index):
		_bars[index].show_ratio(ratio)
		if ratio >= 1.0:
			_bars[index].hide()


## Le compte à rebours ne parvient qu'aux deux joueurs concernés.
func show_capture(capturer_id: int, time_left: float) -> void:
	_capture_label.visible = capturer_id != 0
	_capture_label.text = "Port pris dans %s" % Countdown.text(time_left)


## Le logis du scieur remplace celui du niveau d'avant.
func _show_sawyer(sawmill: Node3D, level: int) -> void:
	if _is_village:
		# La hutte des bûcherons est au milieu de leur camp.
		return
	var old: Node = sawmill.get_node_or_null(SAWYER)
	if old != null:
		sawmill.remove_child(old)
		old.queue_free()
	var house: Node3D = FactionModels.create(FarmhouseModels.sawyer_scene(_faction, level))
	house.name = SAWYER
	sawmill.add_child(house)
	TownLife.animate(house, _faction, ModelScale.BUILDING)
	LanternGlow.light(house, ModelScale.BUILDING)


func _add_details(model: Node3D, building: int, from: int, to: int) -> void:
	# Le grenier d'un village pris continue de grandir comme un grenier.
	var is_islander: bool = _is_granary(building) or (_is_village and building == Building.NONE)
	if _is_village and not is_islander and FactionModels.VILLAGE.has(building):
		return
	for reached: int in range(from + 1, to + 1):
		var detail: Node3D = FactionModels.create(
			FactionModels.upgrade_scene(
				building, reached, Faction.ISLANDER if is_islander else _faction
			)
		)
		detail.name = "Level%d" % reached
		model.add_child(detail)
		if is_islander:
			continue
		# Un port plus grand a plus de monde, qui rentre par les mêmes portes.
		if building == Building.NONE:
			TownLife.animate(detail, _faction, ModelScale.PORT, FactionModels.PORTS[_faction])
		PortCannon.mount(detail, _faction, ModelScale.PORT if building == Building.NONE else ModelScale.BUILDING)
		if _wings.has(building):
			WingModel.follow(detail, model.global_transform, _wings[building])
		LanternGlow.light(detail, ModelScale.BUILDING)


## Un entrepôt qui n'est pas une aile du port : celui d'un village, pris ou non.
func _is_granary(building: int) -> bool:
	return building == Building.WAREHOUSE and not _wings.has(building)


func building_model(building: int) -> Node3D:
	var index: int = _buildings.find(building)
	return null if index < 0 else _models[index]


func model_at(index: int) -> Node3D:
	return _models[index]


## Tourne le quai et son ponton vers la mer. `ground` donne la hauteur du sol en un
## point de la carte.
func face(direction: Vector2, ground: Callable) -> void:
	_body.rotation.y = MapSpace.to_yaw(direction.angle())
	_ground = ground


func add_worksite(
	site_id: int, building: int, place: Vector2, yaw: float, wing: PortWing = null
) -> void:
	if _is_village:
		wing = null
	var is_granary: bool = building == Building.WAREHOUSE and wing == null
	_sites[site_id] = FactionModels.create(FactionModels.building_site_scene(
		building, Faction.ISLANDER if is_granary else _own_faction()
	))
	_site_buildings[site_id] = building
	_add_to_town(_sites[site_id], place, yaw, wing)


## La première construction d'une extension de ce bâtiment (`FarmExtension`), à sa place.
func add_extension_site(site_id: int, index: int, extension: int) -> void:
	_sites[site_id] = ExtensionSites.create(
		extension, _faction, Building.HARVESTS[_buildings[index]], _buildings[index]
	)
	_models[index].add_child(_sites[site_id])
	_seat(_sites[site_id], index, extension, _faction)


## L'amélioration d'un bâtiment, ou du port si `index` vaut -1. `extension` : ce qu'on améliore
## chez lui, et `level` son niveau, ou `FarmExtension.NONE` pour le bâtiment lui-même.
func add_upgrade_site(
	site_id: int, index: int, extension: int = FarmExtension.NONE, level: int = 1
) -> void:
	if index < 0:
		_sites[site_id] = UpgradeWorks.of_port(_own_faction())
		_body.add_child(_sites[site_id])
		return
	var building: int = _buildings[index]
	if extension != FarmExtension.NONE:
		_sites[site_id] = UpgradeWorks.of_extension(
			extension, _faction, Building.HARVESTS[building], level, building
		)
		_models[index].add_child(_sites[site_id])
		_seat(_sites[site_id], index, extension, _faction)
		return
	_sites[site_id] = (
		UpgradeWorks.of_granary() if _is_granary(building)
		else UpgradeWorks.of_building(building, _faction)
	)
	_models[index].add_child(_sites[site_id])
	if _wings.has(building):
		WingModel.follow(_sites[site_id], _models[index].global_transform, _wings[building])


## `progress` : part du travail déjà faite, de 0 à 1.
func show_worksite(site_id: int, progress: float) -> void:
	_stages[site_id] = ConstructionStage.of(progress)
	ConstructionStage.show_layers(_sites[site_id], _stages[site_id])


func worksite_model(site_id: int) -> Node3D:
	return _sites.get(site_id)


func has_worksite(site_id: int) -> bool:
	return _sites.has(site_id)


## Les autres chantiers sont finis ou perdus.
func keep_worksites(site_ids: Array[int]) -> void:
	for site_id: int in _sites.keys():
		if site_id not in site_ids:
			_sites[site_id].queue_free()
			_sites.erase(site_id)
			_site_buildings.erase(site_id)
			_stages.erase(site_id)


## Une aile est à la hauteur du quai. À gauche du port, son modèle se retourne.
func _add_to_town(model: Node3D, place: Vector2, yaw: float, wing: PortWing) -> void:
	add_child(model)
	model.rotation.y = yaw
	model.scale = Vector3.ONE * ModelScale.BUILDING
	model.global_position = MapSpace.to_scene(place)
	if wing == null:
		model.global_position.y = maxf(_ground.call(place) as float, 0.0)
		return
	model.scale.z *= wing.side
	model.global_position.y = _body.global_position.y
	WingModel.follow(model, model.global_transform, wing)
	WingFloor.lay(model, wing, _faction)


## Des caisses sur le quai : une par cargaison en stock.
func show_stockpile(port: Port) -> void:
	var total: int = 0
	for goods: int in port.stockpile:
		total += port.stock_of(goods)
	for index: int in _crates.size():
		(_crates[index] as Node3D).visible = index < total


## Comme pour les navires, le niveau 1 ne s'affiche pas.
func show_level(level: int) -> void:
	_level_label.visible = level > 1
	_level_label.text = "Niv. %d" % level
	_add_details(_body, Building.NONE, _port_level, level)
	_port_level = maxi(_port_level, level)


## Un canon tire vers `target` : renvoie sa bouche, ou `null` s'il n'est pas là. `building` : le Fort, la Tour, ou `Building.NONE` pour la petite tour du quai. `index` : son rang parmi les
## canons du bâtiment, les deux de « Grand fort » en dernier.
func fire_gun(building: int, index: int, target: Vector2) -> Variant:
	var holder: Node3D = _body if building == Building.NONE else building_model(building)
	if holder == null:
		return null
	var cannons: Array[Node] = []
	var last: Array[Node] = []
	for cannon: Node in holder.find_children(PortCannon.NODE_NAME, "", true, false):
		var is_grand: bool = holder.has_node(GRAND_FORT) and holder.get_node(GRAND_FORT).is_ancestor_of(cannon)
		(last if is_grand else cannons).append(cannon)
	cannons.append_array(last)
	if index >= cannons.size():
		return null
	var fired: PortCannon = cannons[index]
	fired.fire()
	return fired.aim(target)


## `is_awaited` : des porteurs apportent encore de quoi commencer.
func show_construction(map: SeaMap, port: Port, is_awaited: bool = false) -> void:
	_build_label.visible = port.is_building()
	_build_label.text = (
		"Navire : %s en route" % Cart.title(_own_faction()) if is_awaited
		else "Navire prêt dans %s" % Countdown.text(port.build_time_left)
	)
	if port.is_building():
		if _slip == null:
			_slip = ShipSlip.new()
			add_child(_slip)
			_slip.build(_own_faction())
		var town: PackedVector2Array = _town_places()
		if town != _slip_town or not _slip.is_settled:
			_slip_town = town
			_slip.settle(Slipway.of(map, port, town))
		_slip.show_progress(port.build_progress())
	elif _slip != null:
		_slip.queue_free()
		_slip = null


## Navire en construction, ou null.
func slip() -> ShipSlip:
	return _slip


## Points de la carte occupés par les bâtiments et les chantiers.
func _town_places() -> PackedVector2Array:
	var places: PackedVector2Array = []
	for model: Node3D in _models + _sites.values():
		places.append(MapSpace.to_map(model.global_position))
	return places


func show_selected(is_selected: bool) -> void:
	_ring.visible = is_selected
	_is_range_shown = is_selected
	_repair_ring.visible = is_selected
	_show_ranges()


## La portée du phare se voit avec celle des canons.
func _show_ranges() -> void:
	_gun_arcs.visible = _is_range_shown and _has_guns
	if _beacon != null:
		_beacon.show_ring(_is_range_shown)
