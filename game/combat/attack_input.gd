class_name AttackInput
extends Node3D
## Attaques des navires sélectionnés, au clavier. E : tir large du côté du pointeur.
## R : capacité du navire. H : lâcher les baleinières. F maintenue : charger un tir long, viser à la souris, relâcher pour tirer.

signal order_given(order: Order)

## Touches physiques : les mêmes lettres sur un clavier QWERTY ou AZERTY.
const WIDE_KEY: Key = KEY_E
const LONG_KEY: Key = KEY_F
const ABILITY_KEY: Key = KEY_R
const WHALEBOATS_KEY: Key = KEY_H
const AIM_COLOR: Color = Color(1.0, 0.86, 0.45, 0.45)
const FULL_COLOR: Color = Color(1.0, 0.5, 0.25, 0.6)
const RANGE_COLOR: Color = Color(1.0, 0.95, 0.8, 0.3)
const HEIGHT: float = 0.4


## Trajectoire des boulets et endroit où ils tomberont.
class Aim:
	extends Node3D
	var _line := MeshInstance3D.new()
	var _material := StandardMaterial3D.new()

	func _init(radius: float) -> void:
		_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		_material.no_depth_test = true
		var quad := PlaneMesh.new()
		quad.size = Vector2(1.0, radius * 2.0)
		quad.material = _material
		_line.mesh = quad
		_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_line)

	func show_shot(from: Vector2, direction: Vector2, distance: float, is_full: bool) -> void:
		position = MapSpace.to_scene(from) + Vector3.UP * HEIGHT
		rotation.y = MapSpace.to_yaw(direction.angle())
		_line.position.x = distance / 2.0
		_line.scale.x = distance
		_material.albedo_color = FULL_COLOR if is_full else AIM_COLOR

	func length() -> float:
		return _line.scale.x


var _fleet: FleetDisplay
var _view: PlayerView
var _balance := Balance.new()
var _selected: Array[int] = []
## Navires qui chargent. La sélection peut changer avant le tir.
var _aiming: Array[int] = []
var _aims: Dictionary[int, Aim] = {}
## Un cercle, ou deux arcs pour un baleinier.
var _ranges: Dictionary[int, MeshInstance3D] = {}
var _pointer: Vector2


func setup(fleet: FleetDisplay) -> void:
	_fleet = fleet


func set_selected(ship_ids: Array[int]) -> void:
	_selected = ship_ids


func show_view(view: PlayerView) -> void:
	_view = view
	_aiming = _aiming.filter(_is_own_ship)


func is_aiming() -> bool:
	return not _aiming.is_empty()


## Longueur de la visée affichée pour ce navire, ou 0.
func aim_length(ship_id: int) -> float:
	return _aims[ship_id].length() if _aims.has(ship_id) else 0.0


func _notification(what: int) -> void:
	# La fenêtre ne saura pas que la touche est relâchée.
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and is_aiming():
		order_given.emit(LongShotSystem.cancel_order(_aiming))
		_aiming = []


## Avant l'interface : relâcher la touche tire, même si un texte a pris le clavier.
func _input(event: InputEvent) -> void:
	var motion := event as InputEventMouse
	if motion != null:
		_pointer = motion.position
	var key := event as InputEventKey
	if key != null and not key.pressed and key.physical_keycode == LONG_KEY and is_aiming():
		var point: Variant = _pointed()
		if point == null:
			order_given.emit(LongShotSystem.cancel_order(_aiming))
		else:
			order_given.emit(LongShotSystem.fire_order(_aiming, point as Vector2))
		_aiming = []


func _unhandled_key_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo or _view == null:
		return
	# Ctrl et compagnie : un raccourci, pas une attaque.
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return
	var ships: Array[int] = _selected.filter(_is_own_ship)
	if ships.is_empty():
		return
	if key.physical_keycode == WIDE_KEY:
		var point: Variant = _pointed()
		if point != null:
			order_given.emit(WideShotSystem.wide_shot_order(ships, point as Vector2))
	elif key.physical_keycode == ABILITY_KEY:
		order_given.emit(AbilitySystem.use_order(ships))
	elif key.physical_keycode == WHALEBOATS_KEY:
		order_given.emit(WhalingSystem.launch_order(ships))
	elif key.physical_keycode == LONG_KEY and not is_aiming():
		order_given.emit(LongShotSystem.charge_order(ships))
		_aiming = ships.filter(
			func(id: int) -> bool: return LongShotSystem.can_charge(_view.ships[id])
		)


func _process(_delta: float) -> void:
	_show_aims()
	_show_ranges()


## La longueur vient de la charge mesurée par l'hôte, pas d'un chronomètre local.
func _show_aims() -> void:
	for ship_id: int in _aims.keys():
		if ship_id not in _aiming:
			_aims[ship_id].queue_free()
			_aims.erase(ship_id)
	var point: Variant = _pointed() if is_aiming() else null
	if point == null:
		return
	for ship_id: int in _aiming:
		if not _aims.has(ship_id):
			_aims[ship_id] = Aim.new(_balance.long_shot_radius)
			add_child(_aims[ship_id])
		var from: Vector2 = _place_of(ship_id)
		var charge: float = _view.ships[ship_id].long_charge
		_aims[ship_id].show_shot(
			from,
			from.direction_to(point as Vector2),
			LongShotSystem.range_for(_balance, _view.ships[ship_id], charge),
			charge >= _balance.long_shot_charge_time
		)


## La portée du tir large, dès qu'un ennemi peut être visé par un tir long.
func _show_ranges() -> void:
	for ship_id: int in _ranges.keys():
		if ship_id not in _selected or not _is_own_ship(ship_id) or not _is_enemy_near(ship_id):
			_ranges[ship_id].queue_free()
			_ranges.erase(ship_id)
	for ship_id: int in _selected:
		if not _is_own_ship(ship_id) or not _is_enemy_near(ship_id):
			continue
		if not _ranges.has(ship_id):
			_ranges[ship_id] = _create_range(_view.ships[ship_id])
			add_child(_ranges[ship_id])
		_ranges[ship_id].position = MapSpace.to_scene(_place_of(ship_id)) + Vector3.UP * HEIGHT
		_ranges[ship_id].rotation.y = _fleet.node_for(ship_id).rotation.y


func _create_range(ship: Ship) -> MeshInstance3D:
	var arc: float = _balance.wide_shot_arc_of(ship)
	if arc < PI:
		var arcs := ShotArcs.new()
		arcs.show_arcs(_balance.wide_shot_range, arc, RANGE_COLOR, 0.25)
		return arcs
	var ring := RangeRing.new()
	ring.show_range(_balance.wide_shot_range, RANGE_COLOR, 0.25)
	return ring


func _is_enemy_near(ship_id: int) -> bool:
	var place: Vector2 = _view.ships[ship_id].position
	return _view.ships.values().any(func(other: Ship) -> bool:
		return (
			other.owner_id != _view.player_id
			and other.position.distance_to(place) <= _balance.long_shot_max_range_of(_view.ships[ship_id])
		)
	)


func _is_own_ship(ship_id: int) -> bool:
	return (
		_view != null and _view.ships.has(ship_id)
		and _view.ships[ship_id].owner_id == _view.player_id
	)


## Là où le navire est affiché, un peu en retard sur la dernière vue.
func _place_of(ship_id: int) -> Vector2:
	var shown: Vector3 = _fleet.node_for(ship_id).position
	return Vector2(shown.x, shown.z)


func _pointed() -> Variant:
	var camera: Camera3D = get_viewport().get_camera_3d()
	return null if camera == null else MapSpace.under_pointer(camera, _pointer)
