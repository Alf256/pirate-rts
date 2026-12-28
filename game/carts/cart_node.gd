class_name CartNode
extends Node3D
## Charrette tirée par une mule, son conducteur à côté. La mule rejoint la place que donne
## l'hôte, les roues suivent dans la ligne des brancards : rien ne glisse, à aucune vitesse.
## Pour repartir en arrière, l'attelage pivote autour de ses roues.
##
## `set_faction`, puis `show_state` à chaque vue.

const MULE: PackedScene = preload("res://assets/models/mule.glb")
const CART: PackedScene = preload("res://assets/models/cart.glb")
const LOADS: Dictionary[int, PackedScene] = {
	Goods.WOOD: preload("res://assets/models/cart_load_wood.glb"),
	Goods.STONE: preload("res://assets/models/cart_load_stone.glb"),
	Goods.GOLD: preload("res://assets/models/cart_load_gold.glb"),
	Goods.FOOD: preload("res://assets/models/cart_load_food.glb"),
	Goods.SPICES: preload("res://assets/models/cart_load_spices.glb"),
	Goods.FURS: preload("res://assets/models/cart_load_furs.glb"),
	Goods.INDIGO: preload("res://assets/models/cart_load_indigo.glb"),
}
## Peinture, ferrures et bâche aux couleurs de chaque camp.
const DRESSES: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/cart_dress_english.glb"),
	Faction.FRENCH: preload("res://assets/models/cart_dress_french.glb"),
	Faction.SPANISH: preload("res://assets/models/cart_dress_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/cart_dress_pirate.glb"),
}
## Tout ce qui se fabrique voyage en caisses et en tonneaux.
const CRATES: PackedScene = preload("res://assets/models/cart_load_goods.glb")

# Cotes des modèles, en mètres.
## De l'essieu au milieu de la mule.
const SHAFTS: float = 2.4
const WHEEL_RADIUS: float = 0.467
const HALF_TRACK: float = 0.8
## Sabots, d'arrière en avant du milieu de la mule, puis de chaque côté.
const HIND_HOOVES: float = -0.75
const FORE_HOOVES: float = 0.5
const HALF_HOOVES: float = 0.17
## Chemin parcouru en un tour de pas : `STRIDE` de `mule.gdshader`.
const STRIDE: float = 1.35
const DRIVER_PLACE: Vector3 = Vector3(0.5, 0.0, -0.78)

## Part de l'écart avec l'hôte rattrapée en une seconde.
const CATCH_UP: float = 3.0
## Sans dépasser ce nombre de fois l'allure de la charrette chez l'hôte.
const HURRY: float = 2.0
const SLOWEST: float = 0.8
## Temps sur lequel cette allure se mesure.
const PACE_TIME: float = 0.4
## Écart en dessous duquel elle est arrivée.
const STILL: float = 0.02
## Au-delà, elle est apparue ailleurs : on ne la voit pas y courir.
const JUMP: float = 14.0
## Angle où le demi-tour est fini.
const STRAIGHT: float = 0.12
## La mule ne se tourne pas plus que cela dans ses brancards.
const BEND: float = 0.6
const EASE: float = 5.0
const TURN_SPEED: float = 6.0
const JOLT: float = 0.012

var _ground: Callable = func(_place: Vector2) -> float: return 0.0
var _target: Vector2
var _is_placed: bool = false
## Mule et essieu sur la carte, et cap des brancards.
var _mule_place: Vector2
var _axle: Vector2
var _heading: Vector2 = Vector2.RIGHT
var _bend: float = 0.0
var _is_turning: bool = false
## Sort d'une cour : elle est déjà tournée vers son chemin.
var _is_leaving: bool = false
var _pace: float = 0.0
var _moved: float = 0.0
var _gait: float = 0.0
var _walk: float = 0.0
var _roll: Vector2
var _carried: int = Goods.NONE
var _load: Node3D
var _dress: Node3D
var _mule: Node3D
var _cart: Node3D
var _driver: MeshInstance3D
var _driver_gait := Gait.new(Gait.LEG * ModelScale.TOWNSFOLK)


func _ready() -> void:
	_mule = _model(MULE)
	_cart = _model(CART)


## `ground` donne la hauteur du sol que l'on voit en un point de la carte, route comprise.
func setup(ground: Callable) -> void:
	_ground = ground


func set_faction(faction: int) -> void:
	_set_all(_mule, &"cloth", FactionColors.HULL[faction])
	_set_all(_cart, &"wheels", FactionColors.HULL[faction])
	_dress = FactionModels.create(DRESSES[faction])
	_cart.add_child(_dress)
	var crowd: Node3D = FactionModels.create(FactionModels.LABOURERS[faction])
	_driver = crowd.find_children("*", "MeshInstance3D", true, false)[0]
	_driver.owner = null
	_driver.get_parent().remove_child(_driver)
	crowd.free()
	_driver.scale = Vector3.ONE * ModelScale.TOWNSFOLK
	add_child(_driver)


## La mule va vers `place`. `carried` : une valeur de `Goods`. Rentrée, elle ne se voit plus.
func show_state(place: Vector3, carried: int, is_home: bool) -> void:
	var target: Vector2 = MapSpace.to_map(place)
	# Rentrée et immobile, il n'y a rien à refaire : c'est le cas de toutes, la nuit.
	var is_elsewhere: bool = is_home and not visible and target != _target
	if not _is_placed or target.distance_to(_mule_place) > JUMP or is_elsewhere:
		_put(target)
	_moved += target.distance_to(_target)
	_target = target
	visible = not is_home
	_show_load(carried)


## Ce qu'elle porte, ou NONE.
func carried() -> int:
	return _carried


## Milieu de la mule, puis de l'essieu, sur la carte.
func places() -> PackedVector2Array:
	return [_mule_place, _axle]


## La mule et la charrette : on clique sur l'une ou l'autre.
func bodies() -> Array[Node3D]:
	return [_mule, _cart]


func is_turning() -> bool:
	return _is_turning


func _model(scene: PackedScene) -> Node3D:
	var model: Node3D = FactionModels.create(scene)
	model.scale = Vector3.ONE * ModelScale.CART
	add_child(model)
	return model


func _show_load(carried: int) -> void:
	if carried == _carried:
		return
	_carried = carried
	if _load != null:
		_load.queue_free()
		_load = null
	if carried != Goods.NONE:
		_load = FactionModels.create(LOADS.get(carried, CRATES))
		_cart.add_child(_load)


func _put(target: Vector2) -> void:
	_mule_place = target
	_axle = target - _heading * SHAFTS * ModelScale.CART
	_target = target
	_moved = 0.0
	_is_turning = false
	_is_leaving = true
	_is_placed = true
	_stand()


func _process(delta: float) -> void:
	if not _is_placed or delta <= 0.0:
		return
	_pace = lerpf(_pace, _moved / delta, minf(delta / PACE_TIME, 1.0))
	_moved = 0.0
	if not visible:
		return
	var step: float = _advance(delta)
	_walk = move_toward(_walk, float(step > 0.0), EASE * delta)
	_gait = fposmod(_gait + step / (STRIDE * ModelScale.CART), 1.0)
	_stand(delta)


## Fait avancer l'attelage, et rend le chemin de la mule.
func _advance(delta: float) -> float:
	var gap: Vector2 = _target - _mule_place
	var top: float = maxf(_pace * HURRY, SLOWEST)
	var step: float = minf(minf(gap.length() * CATCH_UP, top) * delta, gap.length())
	var shafts: float = SHAFTS * ModelScale.CART
	if _is_leaving and gap.length() > STILL:
		_is_leaving = false
		_heading = gap.normalized()
		_axle = _mule_place - _heading * shafts
	var way: Vector2 = _target - _axle
	# L'hôte est reparti en arrière. Elle attend qu'il ait dépassé les roues pour tourner.
	if not _is_turning and way.dot(_heading) < 0.0:
		_is_turning = true
	if _is_turning:
		return _pivot(way, top * delta, shafts)
	if gap.length() < STILL or gap.dot(_heading) < 0.0:
		_lean(0.0, delta)
		return 0.0
	_mule_place += gap.normalized() * step
	var before: Vector2 = _heading
	var axle: Vector2 = _axle
	_heading = (_mule_place - _axle).normalized()
	_axle = _mule_place - _heading * shafts
	_turn_wheels((_axle - axle).dot(_heading), before.angle_to(_heading))
	_lean(_heading.angle_to(gap), delta)
	return step


## Les roues tournent en sens contraire, la mule décrit un arc autour d'elles.
func _pivot(way: Vector2, step: float, shafts: float) -> float:
	var left: float = _heading.angle_to(way)
	var turn: float = signf(left) * minf(step / shafts, absf(left))
	_heading = _heading.rotated(turn)
	_mule_place = _axle + _heading * shafts
	_turn_wheels(0.0, turn)
	_bend = move_toward(_bend, signf(left) * BEND, step / shafts)
	_is_turning = absf(left) - absf(turn) > STRAIGHT
	return absf(turn) * shafts


func _lean(bend: float, delta: float) -> void:
	_bend = lerpf(_bend, clampf(bend, -BEND, BEND), minf(TURN_SPEED * delta, 1.0))


## Chaque roue roule sur le chemin qu'elle fait, plus long à l'extérieur du virage.
func _turn_wheels(ahead: float, turn: float) -> void:
	var aside: float = turn * HALF_TRACK * ModelScale.CART
	_roll += Vector2(ahead + aside, ahead - aside) / (WHEEL_RADIUS * ModelScale.CART)


## `delta` : temps passé depuis la dernière fois, 0 s'il vient d'être posé.
func _stand(delta: float = 0.0) -> void:
	var mule_way: Vector2 = _heading.rotated(_bend)
	var hind: Vector2 = mule_way * HIND_HOOVES * ModelScale.CART
	_lay(_mule, _mule_place + hind, mule_way, FORE_HOOVES - HIND_HOOVES, HALF_HOOVES)
	_mule.position -= _mule.basis.x * HIND_HOOVES
	_lay(_cart, _axle, _heading, SHAFTS, HALF_TRACK)
	_cart.position.y += absf(sin(_roll.x * 1.7)) * JOLT * _walk
	_set_all(_mule, &"gait", _gait)
	_set_all(_mule, &"walk", _walk)
	_set_all(_cart, &"roll", _roll)
	if _driver == null:
		return
	var place := Vector2(DRIVER_PLACE.x, DRIVER_PLACE.z) * ModelScale.CART
	var here: Vector2 = _mule_place + place.rotated(mule_way.angle())
	_driver_gait.advance(MapSpace.to_map(_driver.position).distance_to(here), delta)
	_driver.position = _on_ground(here)
	_driver.rotation.y = MapSpace.to_yaw(mule_way.angle())
	_driver_gait.show_on(_driver)


## Pose un modèle sur ce qui touche le sol à cette place, puis sur ce qui le touche `reach` mètres
## plus loin dans `way`. `half` : écart de chaque côté.
func _lay(model: Node3D, place: Vector2, way: Vector2, reach: float, half: float) -> void:
	var aside: Vector2 = way.rotated(PI / 2.0) * half * ModelScale.CART
	var right: Vector3 = _on_ground(place + aside)
	var left: Vector3 = _on_ground(place - aside)
	var here: Vector3 = (right + left) / 2.0
	var ahead: Vector2 = place + way * reach * ModelScale.CART
	var front: Vector3 = (_on_ground(ahead + aside) + _on_ground(ahead - aside)) / 2.0
	var forward: Vector3 = (front - here).normalized()
	var up: Vector3 = (right - left).cross(forward).normalized()
	model.transform = Transform3D(
		Basis(forward, up, forward.cross(up)).scaled(Vector3.ONE * ModelScale.CART), here
	)


func _on_ground(place: Vector2) -> Vector3:
	return MapSpace.to_scene(place) + Vector3.UP * maxf(_ground.call(place) as float, 0.0)


static func _set_all(model: Node3D, parameter: StringName, value: Variant) -> void:
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.set_instance_shader_parameter(parameter, value)
