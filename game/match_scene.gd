class_name MatchScene
extends Node3D
## Affiche la partie d'un joueur à partir de ce que lui envoie son MatchClient.

var _client: MatchClient
var _map: SeaMap
var _camera_placed: bool = false

var _soldiers_hover := SoldiersHover.new()

@onready var _camera: MatchCamera = $MatchCamera
@onready var _fleet: FleetDisplay = $FleetDisplay
@onready var _orders: OrderInput = $OrderInput
@onready var _sun: DirectionalLight3D = $Sun
@onready var _day_light: DayLight = $DayLight
@onready var _sea: Sea = $Sea
@onready var _map_display: MapDisplay = $MapDisplay
@onready var _deposits: DepositDisplay = $DepositDisplay
@onready var _wildlife: Wildlife = $Wildlife
@onready var _whales: WhaleDisplay = $WhaleDisplay
@onready var _whaleboats: WhaleboatDisplay = $WhaleboatDisplay
@onready var _selection: Selection = $Interface/Selection
@onready var _ports: PortDisplay = $PortDisplay
@onready var _roads: RoadDisplay = $RoadDisplay
@onready var _settlers: SettlersDisplay = $SettlersDisplay
@onready var _worksites: WorksiteDisplay = $WorksiteDisplay
@onready var _settlers_selection: SettlersSelection = $SettlersSelection
@onready var _soldiers: SoldiersDisplay = $SoldiersDisplay
@onready var _barrels: BarrelDisplay = $BarrelDisplay
@onready var _soldiers_selection: SoldiersSelection = $SoldiersSelection
@onready var _loading_menu: LoadingMenu = $Interface/LoadingMenu
@onready var _port_sites: PortSiteDisplay = $PortSiteDisplay
@onready var _voyages: VoyagePanel = $Interface/VoyagePanel
@onready var _voyage_markers: VoyageMarkers = $VoyageMarkers
@onready var _score: ScorePanel = $Interface/ScorePanel
@onready var _skills: SkillsScreen = $Interface/SkillsScreen
@onready var _quests: QuestPanel = $Interface/QuestPanel
@onready var _sea_route: SeaRoute = $SeaRoute
@onready var _combat: CombatDisplay = $CombatDisplay
@onready var _lights: LightDisplay = $LightDisplay
@onready var _wake_trails: WakeTrailDisplay = $WakeTrailDisplay
@onready var _whale_trails: WhaleTrailDisplay = $WhaleTrailDisplay
@onready var _long_shots: LongShotDisplay = $LongShotDisplay
@onready var _attacks: AttackInput = $AttackInput
@onready var _wrecks: WreckDisplay = $WreckDisplay
@onready var _storms: StormDisplay = $StormDisplay
@onready var _wind: WindDisplay = $WindDisplay
@onready var _fog: FogDisplay = $FogDisplay
@onready var _control_bar: ControlBar = $Interface/ControlBar
@onready var _alert: AttackAlert = $AttackAlert
@onready var _placement: BuildingPlacement = $BuildingPlacement
@onready var _opening: OpeningPlacement = $OpeningPlacement


## À appeler avant d'ajouter la scène à l'arbre.
func setup(client: MatchClient, map: SeaMap) -> void:
	_client = client
	_map = map


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Sans Vulkan, une lumière avec ombres brûle les couleurs claires.
		_sun.shadow_enabled = false
	_day_light.setup(_sun, ($Environment as WorldEnvironment).environment)
	_map_display.show_map(_map)
	_sea.show_shore(_map_display.shore)
	_deposits.show_deposits(_map, _map_display.ground_height)
	_settlers.setup(_map_display.ground_height)
	_worksites.setup(_map, _map_display.ground_height)
	_roads.setup(_map_display.ground_height)
	_soldiers.setup(_map_display.ground_height)
	_soldiers_hover.setup(_soldiers)
	$Interface.add_child(_soldiers_hover)
	_barrels.setup(_map_display.ground_height)
	_wildlife.show_wildlife(_map, _map_display.ground_height, _map_display.felled)
	_whaleboats.setup(_fleet, _whales)
	_ports.setup(_map, _map_display.ground_height)
	_combat.setup(_map_display.ground_height)
	_ports.ground_taken.connect(_map_display.build_on)
	_ports.town_changed.connect(_level_town)
	_roads.ground_taken.connect(_map_display.build_on)
	_settlers.ground_taken.connect(_map_display.clear_ground)
	_camera.limit_to(_map.bounds)
	_camera.show_ground(_map)
	get_viewport().size_changed.connect(_fit_camera)
	_score.resized.connect(_fit_camera)
	_fit_camera()
	_selection.setup(_fleet)
	_settlers_selection.setup(_map, _map_display.felled, _settlers, _deposits)
	_soldiers_selection.setup(_map, _soldiers, _fleet, _settlers, _ports)
	_orders.setup(_map, _soldiers_selection)
	_placement.setup(_map, _map_display.felled)
	_placement.order_given.connect(_client.send_order)
	_placement.refused.connect(_score.show_notice)
	_control_bar.place_wanted.connect(_placement.start)
	_control_bar.port_selected.connect(_placement.stop.unbind(1))
	_opening.setup(_map, _deposits)
	_opening.order_given.connect(_client.send_order)
	_opening.refused.connect(_score.show_notice)
	_opening.looked_at.connect(_camera.look_at_map)
	_control_bar.place_wanted.connect(_opening.stop.unbind(2))
	_control_bar.deposit_wanted.connect(_placement.stop.unbind(2))
	_control_bar.deposit_wanted.connect(_opening.start)
	_control_bar.port_selected.connect(_opening.stop.unbind(1))
	for placement: Node3D in [_placement, _opening]:
		placement.visibility_changed.connect(func() -> void:
			_control_bar.set_placing(_placement.visible or _opening.visible)
		)
	_fog.setup(_fleet, _map.bounds, _map_display.shore)
	_control_bar.minimap.setup(_map, _camera, _fog)
	_control_bar.exploitation_menu.setup(_map, _map_display.ground_height)
	_alert.setup(_camera, _score, _control_bar.minimap)
	_control_bar.minimap.looked_at.connect(_camera.look_at_map)
	_control_bar.minimap.destination_chosen.connect(_orders.move_selected_to)
	_selection.changed.connect(_orders.set_selected)
	_attacks.setup(_fleet)
	_attacks.order_given.connect(_client.send_order)
	_selection.changed.connect(_attacks.set_selected)
	_selection.changed.connect(_whaleboats.set_selected)
	_selection.changed.connect(_control_bar.set_selected)
	_selection.missed.connect(_on_ships_missed)
	_selection.framed.connect(_on_framed)
	_selection.replaced.connect(func() -> void: _soldiers_selection.choose([]))
	_selection.changed.connect(func(ship_ids: Array[int]) -> void:
		_soldiers_selection.is_with_ships = not ship_ids.is_empty()
	)
	_control_bar.port_selected.connect(func(port_id: int) -> void:
		if port_id != 0:
			_soldiers_selection.choose([])
	)
	_soldiers_selection.chosen.connect(_control_bar.select_soldiers)
	_soldiers_selection.chosen.connect(_soldiers.set_chosen)
	_soldiers_selection.order_given.connect(_client.send_order)
	_settlers_selection.picked.connect(_control_bar.select_settlers)
	_settlers_selection.grouped.connect(_control_bar.show_settlers_group)
	_settlers_selection.sent.connect(_score.show_notice)
	_settlers_selection.order_given.connect(_client.send_order)
	_control_bar.settlers_chosen.connect(_settlers_selection.show_chosen)
	_client.view_received.connect(_on_view_received)
	_client.event_received.connect(_map_display.show_event)
	_client.event_received.connect(_wildlife.show_event)
	_client.event_received.connect(_combat.show_event)
	_client.event_received.connect(_fleet.show_event)
	_client.event_received.connect(_whaleboats.show_event)
	_client.event_received.connect(_score.show_event)
	_client.event_received.connect(_soldiers.show_event)
	_client.event_received.connect(_barrels.show_event)
	_client.event_received.connect(_settlers.show_event)
	_client.event_received.connect(_alert.show_event)
	_client.order_rejected.connect(_score.show_notice)
	_orders.order_given.connect(_client.send_order)
	_orders.loading_requested.connect(_loading_menu.open)
	_loading_menu.order_given.connect(_client.send_order)
	_control_bar.order_given.connect(_client.send_order)
	_control_bar.port_selected.connect(_ports.show_selected)
	_control_bar.port_opened.connect(_ports.show_opened)
	_control_bar.port_selected.connect(_deposits.show_selected)
	_voyages.order_given.connect(_client.send_order)
	_skills.order_given.connect(_client.send_order)
	_quests.order_given.connect(_client.send_order)
	_voyages.shown_on_map.connect(_camera.look_at_map)


## Un clic à côté des navires vise des soldats, sinon des colons.
func _on_ships_missed(pointer: Vector2, is_adding: bool) -> void:
	if not _soldiers_selection.pick(pointer, is_adding) and not _has_troops():
		_settlers_selection.pick(pointer, is_adding)


## Les colons ne se mêlent pas aux navires et aux soldats : rassembler ses troupes ne
## vide pas les champs.
func _on_framed(rectangle: Rect2, is_adding: bool) -> void:
	_soldiers_selection.frame(rectangle, is_adding)
	if not _has_troops():
		_settlers_selection.frame(rectangle, is_adding)


func _has_troops() -> bool:
	return not (_selection.selected_ids().is_empty() and _soldiers_selection.chosen_ids().is_empty())


func _fit_camera() -> void:
	_camera.fit_below(_score.bar_height())
	_control_bar.fit_below(_score.bar_height())


## Les routes proches suivent le sol : elles se redessinent ensuite, avec la même vue.
func _level_town(port_id: int, places: PackedVector2Array) -> void:
	for place: Vector2 in _map_display.level_town(port_id, places):
		_roads.forget_around(place, LevelledGround.REACH)


func _on_view_received(view: PlayerView) -> void:
	_day_light.show_view(view)
	_fleet.show_view(view)
	_ports.show_view(view)
	_deposits.show_view(view)
	_wildlife.show_view(view)
	_whales.show_view(view)
	_whaleboats.show_view(view)
	_roads.show_view(view)
	_settlers.show_view(view)
	_worksites.show_view(view)
	_soldiers.show_view(view)
	_soldiers_hover.show_view(view)
	_barrels.show_view(view)
	_loading_menu.show_view(view)
	_port_sites.show_view(view)
	_score.show_view(view)
	_voyages.show_view(view)
	_skills.show_view(view)
	_quests.show_view(view)
	_sea_route.show_view(view)
	_voyage_markers.show_view(view)
	_lights.show_view(view)
	_wake_trails.show_view(view)
	_whale_trails.show_view(view)
	_storms.show_view(view)
	_wrecks.show_view(view)
	_wind.show_view(view)
	_fog.show_view(view)
	_ports.show_known(_fog.is_known)
	_port_sites.show_known(_fog.is_known)
	_settlers_selection.show_view(view)
	_placement.show_view(view)
	_opening.show_view(view)
	_control_bar.show_view(view)
	_soldiers_selection.show_view(view)
	_selection.show_view(view)
	_orders.show_view(view)
	_attacks.show_view(view)
	_long_shots.show_view(view)
	if not _camera_placed and not view.own_ships().is_empty():
		_camera.look_at_map(view.own_ships()[0].position)
		_camera_placed = true
