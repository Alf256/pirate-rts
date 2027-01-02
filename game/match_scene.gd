class_name MatchScene
extends Node3D
## Affiche la partie d'un joueur à partir de ce que lui envoie son MatchClient.

var _client: MatchClient
var _map: SeaMap
var _camera_placed: bool = false

var _soldiers_hover := SoldiersHover.new()
var _sea_hover := SeaHover.new()
var _tower_arcs := TowerArcs.new()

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
@onready var _fishing: FishingDisplay = $FishingDisplay
@onready var _selection: Selection = $Interface/Selection
@onready var _ports: PortDisplay = $PortDisplay
@onready var _roads: RoadDisplay = $RoadDisplay
@onready var _worksites: WorksiteDisplay = $WorksiteDisplay
@onready var _woodcutters: WoodcutterDisplay = $WoodcutterDisplay
@onready var _soldiers: SoldiersDisplay = $SoldiersDisplay
@onready var _barrels: BarrelDisplay = $BarrelDisplay
@onready var _marmosets: MarmosetDisplay = $MarmosetDisplay
@onready var _soldiers_selection: SoldiersSelection = $SoldiersSelection
@onready var _exchange: ExchangePanel = $Interface/ExchangePanel
@onready var _port_sites: PortSiteDisplay = $PortSiteDisplay
@onready var _voyages: VoyagePanel = $Interface/VoyagePanel
@onready var _voyage_markers: VoyageMarkers = $VoyageMarkers
@onready var _score: ScorePanel = $Interface/ScorePanel
@onready var _skills: SkillsScreen = $Interface/SkillsScreen
@onready var _naming: ColonyNaming = $Interface/ColonyNaming
@onready var _quests: QuestPanel = $Interface/QuestPanel
@onready var _commissions: CommissionStrips = $Interface/CommissionStrips
@onready var _sea_route: SeaRoute = $SeaRoute
@onready var _combat: CombatDisplay = $CombatDisplay
@onready var _lights: LightDisplay = $LightDisplay
@onready var _wake_trails: WakeTrailDisplay = $WakeTrailDisplay
@onready var _shot_preview: ShotPreview = $ShotPreview
@onready var _attacks: AttackInput = $AttackInput
@onready var _wrecks: WreckDisplay = $WreckDisplay
@onready var _derelicts: DerelictDisplay = $DerelictDisplay
@onready var _relics: RelicDisplay = $RelicDisplay
@onready var _storms: StormDisplay = $StormDisplay
@onready var _wind: WindDisplay = $WindDisplay
@onready var _ambience: AmbienceDisplay = $AmbienceDisplay
@onready var _fog: FogDisplay = $FogDisplay
@onready var _control_bar: ControlBar = $Interface/ControlBar
@onready var _alert: AttackAlert = $AttackAlert
@onready var _placement: BuildingPlacement = $BuildingPlacement
@onready var _opening: OpeningPlacement = $OpeningPlacement
@onready var _extending: ExtensionPlacement = $ExtensionPlacement


## À appeler avant d'ajouter la scène à l'arbre.
func setup(client: MatchClient, map: SeaMap) -> void:
	_client = client
	_map = map


func _ready() -> void:
	if RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# Sans Vulkan, une lumière avec ombres brûle les couleurs claires.
		_sun.shadow_enabled = false
	# Pendant une pause, on regarde encore la carte et les menus.
	for node: Node in [
		_camera, $Interface, _orders, _attacks, _soldiers_selection, _placement, _opening, _extending,
		_alert,
	]:
		node.process_mode = Node.PROCESS_MODE_ALWAYS
	_day_light.setup(_sun, ($Environment as WorldEnvironment).environment)
	_map_display.show_map(_map)
	_sea.show_shore(_map_display.shore)
	_ambience.setup(
		_map, _map_display.felled, ($Environment as WorldEnvironment).environment
	)
	_deposits.show_deposits(_map, _map_display.ground_height)
	_worksites.setup(_map, _map_display.ground_height)
	_woodcutters.setup(
		_map, _map_display.ground_height, _fog.is_in_sight, _map_display.falling_tree
	)
	_roads.setup(_map_display.surface_height)
	_soldiers.setup(_map_display.ground_height, _map_display.dug_rise)
	_soldiers_hover.setup(_soldiers)
	$Interface.add_child(_soldiers_hover)
	_sea_hover.setup(_fleet, _whales)
	$Interface.add_child(_sea_hover)
	_barrels.setup(_map_display.ground_height)
	_marmosets.setup(_map_display.ground_height)
	_relics.setup(_map_display.ground_height)
	_wildlife.show_wildlife(_map, _map_display.ground_height, _map_display.felled, _fog.is_in_sight)
	_deposits.show_herds(_wildlife.herd_of)
	_whaleboats.setup(_fleet, _whales)
	_fishing.setup(_fleet)
	_ports.setup(_map, _map_display.ground_height)
	_combat.setup(_map_display.ground_height, _ports.fire_gun, _fleet.muzzles)
	_ports.ground_taken.connect(_map_display.build_on)
	_ports.town_changed.connect(_level_town)
	_roads.ground_taken.connect(_map_display.build_on)
	_camera.limit_to(_map.bounds)
	_camera.show_ground(_map)
	get_viewport().size_changed.connect(_fit_camera)
	_score.resized.connect(_fit_camera)
	_fit_camera()
	_selection.setup(_fleet)
	_soldiers_selection.setup(_map, _soldiers, _fleet, _roads, _ports)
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
	_extending.setup(_map, _map_display.ground_height)
	_extending.fence_covered.connect(_cover_fence)
	_extending.order_given.connect(_client.send_order)
	_extending.refused.connect(_score.show_notice)
	_control_bar.extension_wanted.connect(_start_extension)
	_control_bar.place_wanted.connect(_extending.stop.unbind(2))
	_control_bar.deposit_wanted.connect(_extending.stop.unbind(2))
	_control_bar.port_selected.connect(_extending.stop.unbind(1))
	for placement: Node3D in [_placement, _opening, _extending]:
		placement.visibility_changed.connect(func() -> void:
			_control_bar.set_placing(
				_placement.visible or _opening.visible or _extending.visible
			)
		)
	_fog.setup(_fleet, _map.bounds, _map_display.shore)
	_control_bar.minimap.setup(_map, _camera, _fog)
	_control_bar.fire_controls.setup(_map)
	_control_bar.building_menu.setup(_map, _map_display.ground_height)
	_tower_arcs.setup(_map, _map_display.ground_height)
	add_child(_tower_arcs)
	_control_bar.building_menu.tower_shown.connect(_tower_arcs.show_tower)
	_alert.setup(_camera, _score, _control_bar.minimap)
	_control_bar.minimap.looked_at.connect(_camera.look_at_map)
	_control_bar.minimap.destination_chosen.connect(_orders.move_selected_to)
	_selection.changed.connect(_orders.set_selected)
	_shot_preview.setup(_fleet, _orders, _whales)
	_selection.changed.connect(_shot_preview.set_selected)
	_attacks.order_given.connect(_client.send_order)
	_selection.changed.connect(_attacks.set_selected)
	_selection.changed.connect(_whaleboats.set_selected)
	_selection.changed.connect(_fishing.set_selected)
	_selection.changed.connect(_control_bar.set_selected)
	_selection.missed.connect(_soldiers_selection.pick)
	_selection.framed.connect(_soldiers_selection.frame)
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
	_client.view_received.connect(_on_view_received)
	_client.event_received.connect(_map_display.show_event)
	_client.event_received.connect(_wildlife.show_event)
	_client.event_received.connect(_combat.show_event)
	_client.event_received.connect(_fleet.show_event)
	_client.event_received.connect(_whaleboats.show_event)
	_client.event_received.connect(_score.show_event)
	_client.event_received.connect(_soldiers.show_event)
	_client.event_received.connect(_deposits.show_event)
	_client.event_received.connect(_barrels.show_event)
	_client.event_received.connect(_alert.show_event)
	_client.view_received.connect(_alert.show_view)
	_client.order_rejected.connect(_score.show_notice)
	_orders.order_given.connect(_client.send_order)
	_orders.advised.connect(_score.show_notice)
	_orders.exchange_requested.connect(_exchange.open)
	_exchange.order_given.connect(_client.send_order)
	_control_bar.order_given.connect(_client.send_order)
	_control_bar.port_selected.connect(_ports.show_selected)
	_control_bar.port_opened.connect(_ports.show_opened)
	_control_bar.port_selected.connect(_deposits.show_selected)
	_control_bar.port_selected.connect(_score.select_port)
	_voyages.order_given.connect(_client.send_order)
	_skills.order_given.connect(_client.send_order)
	# Le livre de bord couvre tout l'écran au début : la colonie se nomme après.
	_naming.is_waiting = _skills.is_open
	_naming.order_given.connect(_client.send_order)
	_client.event_received.connect(_naming.show_event)
	_quests.order_given.connect(_client.send_order)
	_quests.shown_on_map.connect(_camera.look_at_map)
	_commissions.stay_under(_quests)
	_commissions.colony_chosen.connect(func(port: Port) -> void:
		_camera.look_at_map(port.position)
		_selection.clear()
		_control_bar.open_port(port.id)
	)
	_voyages.shown_on_map.connect(_camera.look_at_map)


func _fit_camera() -> void:
	_camera.fit_below(_score.bar_height())
	_control_bar.fit_below(_score.bar_height())


## Les routes proches suivent le sol : elles se redessinent ensuite, avec la même vue.
## Le menu de l'exploitation laisse la place à l'aperçu.
func _start_extension(order: Order) -> void:
	_control_bar.building_menu.close()
	_placement.stop()
	_opening.stop()
	_extending.start(order)


func _cover_fence(port_id: int, goods: int, place: Vector2, is_covered: bool) -> void:
	if goods != Goods.NONE:
		_deposits.cover_fence(port_id, goods, is_covered)
	else:
		_ports.cover_fence(port_id, place, is_covered)


func _level_town(
	port_id: int, places: PackedVector2Array, levels: Dictionary[Vector2, Vector2]
) -> void:
	for place: Vector2 in _map_display.level_town(port_id, places, levels):
		_roads.forget_around(place, LevelledGround.REACH)


func _on_view_received(view: PlayerView) -> void:
	_day_light.show_view(view)
	_fleet.show_view(view)
	_ports.show_view(view)
	_deposits.show_view(view)
	_wildlife.show_view(view)
	_whales.show_view(view)
	_whaleboats.show_view(view)
	_fishing.show_view(view)
	_roads.show_view(view)
	_worksites.show_view(view)
	_woodcutters.show_view(view)
	_soldiers.show_view(view)
	_soldiers_hover.show_view(view)
	_sea_hover.show_view(view)
	_barrels.show_view(view)
	_marmosets.show_view(view)
	_exchange.show_view(view)
	_port_sites.show_view(view)
	_score.show_view(view)
	_voyages.show_view(view)
	_skills.show_view(view)
	_naming.show_view(view)
	_quests.show_view(view)
	_commissions.show_view(view)
	_sea_route.show_view(view)
	_voyage_markers.show_view(view)
	_lights.show_view(view)
	_wake_trails.show_view(view)
	_storms.show_view(view)
	_wrecks.show_view(view)
	_derelicts.show_view(view)
	_relics.show_view(view)
	_wind.show_view(view)
	_ambience.show_view(view)
	_fog.show_view(view)
	_ports.show_known(_fog.is_known)
	_port_sites.show_known(_fog.is_known)
	_placement.show_view(view)
	_opening.show_view(view)
	_extending.show_view(view)
	_control_bar.show_view(view)
	_soldiers_selection.show_view(view)
	_selection.show_view(view)
	_orders.show_view(view)
	_attacks.show_view(view)
	_shot_preview.show_view(view)
	if not _camera_placed and not view.own_ships().is_empty():
		_camera.look_at_map(view.own_ships()[0].position)
		_camera_placed = true
