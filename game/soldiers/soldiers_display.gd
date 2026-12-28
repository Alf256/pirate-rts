class_name SoldiersDisplay
extends Node3D
## Affiche les soldats à terre de la vue reçue. À bord, c'est le navire qui les annonce.
## Une barre dit combien restent debout, au-dessus des unités choisies ou tout juste touchées.

const SOLDIERS_SCENE: PackedScene = preload("res://game/soldiers/soldiers_node.tscn")
const BAR_SCENE: PackedScene = preload("res://game/ships/hull_bar.tscn")

## Le temps que des soldats tombés disparaissent.
const BURIAL_TIME: float = SoldiersNode.SUNK + 0.5
## Vol d'une balle jusqu'à un navire.
const SHOT_TIME: float = 0.15

## Ce que le modèle tient pour chaque arme.
const STANCES: Dictionary[int, SoldiersNode.Weapon] = {
	SoldiersWeapon.MUSKET: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.GRENADES: SoldiersNode.Weapon.GRENADE,
	SoldiersWeapon.ARQUEBUS: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.SWORD: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.LONG_RIFLE: SoldiersNode.Weapon.GUN,
	SoldiersWeapon.SABRE: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.CANNON: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.PIKE: SoldiersNode.Weapon.PIKE,
	SoldiersWeapon.POWDER_BARREL: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.WAR_CLUB: SoldiersNode.Weapon.BLADE,
	SoldiersWeapon.MARMOSETS: SoldiersNode.Weapon.BLADE,
}
## Si près de l'impact, on les tient pour visés.
const STRUCK: float = 2.0
## Vol d'une grenade.
const THROW_TIME: float = 0.5

## Hauteur des personnages, sous leur barre, et place de cette barre.
const HEIGHT: float = 2.0
const BAR_HEIGHT: float = 4.0
const BAR_SCALE: float = 0.7
## Temps d'affichage de la barre après une perte, en secondes de la partie.
const HIT_TIME: float = 5.0

var _nodes: Dictionary[int, SoldiersNode] = {}
var _bars: Dictionary[int, HullBar] = {}
var _counts: Dictionary[int, int] = {}
## Heure de la dernière perte de chaque unité.
var _hit_times: Dictionary[int, float] = {}
var _chosen: Array[int] = []
var _view: PlayerView
## Dernier coup vu : là où il tombe, sa direction, s'il projette, et le temps avant l'impact.
var _blow: Array = []
var _ground: Callable
var _dug_rise: Callable


## `ground` donne la hauteur du sol en un point de la carte.
## `dug_rise` : ce qu'un trou y ajoute, ou lui retire.
func setup(ground: Callable, dug_rise: Callable = Callable()) -> void:
	_ground = ground
	_dug_rise = dug_rise


func set_chosen(soldiers_ids: Array[int]) -> void:
	_chosen = soldiers_ids
	_show_bars()


func show_view(view: PlayerView) -> void:
	_view = view
	for soldiers_id: int in _nodes.keys():
		if not view.soldiers.has(soldiers_id) or view.soldiers[soldiers_id].is_aboard():
			_bars[soldiers_id].show_ratio(0.0)
			_dismiss(_nodes[soldiers_id])
			_nodes.erase(soldiers_id)
			_bars.erase(soldiers_id)
			_counts.erase(soldiers_id)
			_hit_times.erase(soldiers_id)
	for soldiers: Soldiers in view.soldiers.values():
		if soldiers.is_aboard():
			continue
		var place: Vector3 = _place_at(soldiers.position)
		if not _nodes.has(soldiers.id):
			_add(soldiers, place)
		_nodes[soldiers.id].show_place(place)
		_nodes[soldiers.id].show_count(soldiers.count)
		_nodes[soldiers.id].show_weapon(_stance_of(soldiers))
		_nodes[soldiers.id].show_digging(soldiers.dig_way if soldiers.is_digging() else Vector2.ZERO)
		_nodes[soldiers.id].show_marmosets(soldiers.marmosets)
		if soldiers.count < _counts.get(soldiers.id, 0):
			_hit_times[soldiers.id] = view.time
		_counts[soldiers.id] = soldiers.count
	_show_bars()


## Leurs morts restent sur place un moment.
func _dismiss(node: SoldiersNode) -> void:
	if node.leave_bodies():
		get_tree().create_timer(BURIAL_TIME, false).timeout.connect(node.queue_free)
	else:
		node.queue_free()


static func _stance_of(soldiers: Soldiers) -> SoldiersNode.Weapon:
	if soldiers.is_digging():
		return SoldiersNode.Weapon.SHOVEL
	if not soldiers.is_hand_to_hand:
		return STANCES[soldiers.weapon]
	if soldiers.weapon == SoldiersWeapon.CANNON:
		return SoldiersNode.Weapon.BLADE  # Leurs outils.
	return (
		SoldiersNode.Weapon.BAYONET if SoldiersWeapon.has_bayonet(soldiers.weapon)
		else SoldiersNode.Weapon.BUTT
	)


func _show_bars() -> void:
	for soldiers_id: int in _bars:
		var unit: Soldiers = _view.soldiers.get(soldiers_id)
		var is_shown: bool = unit != null and (
			soldiers_id in _chosen
			or _view.time - _hit_times.get(soldiers_id, -INF) < HIT_TIME
		)
		_bars[soldiers_id].show_ratio(
			float(unit.count) / _view.balance().unit_size_of(unit) if is_shown else 0.0
		)


func show_event(event: MatchEvent) -> void:
	if event.type == LandCombatSystem.FIRED:
		_show_shots(event)
	elif event.type == GroundSystem.STRUCK:
		var place: Vector2 = event.data["position"]
		_show_blow(event.data.get("from", place + Vector2.from_angle(randf() * TAU)) as Vector2, place, true, MapDisplay.FLIGHT)
	elif event.type == LandCombatSystem.LOST:
		_show_loss(event)


func _show_shots(event: MatchEvent) -> void:
	var from: Vector2 = event.data["from"]
	var to: Vector2 = event.data["to"]
	var node: SoldiersNode = node_for(event.data["soldiers_id"] as int)
	if node != null:
		var unit: Soldiers = _view.soldiers.get(event.data["soldiers_id"])
		node.fire(to - from, _view.balance().soldiers_reload_time_of(unit) if unit != null else 0.0, event.data["is_hand_to_hand"] as bool)
	var is_thrown: bool = event.data["weapon"] == SoldiersWeapon.GRENADES and not event.data["is_hand_to_hand"]
	var is_blast: bool = is_thrown or (event.data["weapon"] == SoldiersWeapon.CANNON and not event.data["is_hand_to_hand"])
	_show_blow(from, to, is_blast, SoldiersNode.SHOT + (THROW_TIME if is_thrown else 0.0))
	if is_thrown:
		add_child(GrenadeEffect.create(_place_at(to), SoldiersNode.SHOT + THROW_TIME))
	if event.data["at_ship"]:
		add_child(ImpactEffect.create(to, true, SoldiersNode.SHOT + SHOT_TIME))


## Ceux qui sont visés tomberont quand le coup arrivera, poussés par lui.
func _show_blow(from: Vector2, to: Vector2, is_blast: bool, delay: float) -> void:
	_blow = [to, to - from, is_blast, delay]
	for unit: Soldiers in _view.soldiers.values():
		if _nodes.has(unit.id) and unit.position.distance_to(to) < STRUCK:
			_nodes[unit.id].show_blow(_blow[1] as Vector2, _blow[2] as bool, _blow[3] as float)


## La vue ne les contient déjà plus : on montre la chute des derniers.
func _show_loss(event: MatchEvent) -> void:
	var node: SoldiersNode = SOLDIERS_SCENE.instantiate()
	add_child(node)
	node.position = _place_at(event.data["position"] as Vector2)
	node.dug_rise = _dug_rise
	node.set_unit(event.data["faction"] as int, event.data["weapon"] as int)
	node.show_weapon(STANCES[event.data["weapon"]])
	node.show_place(node.position)
	node.show_count(event.data["count"] as int, true)
	if not _blow.is_empty() and (event.data["position"] as Vector2).distance_to(_blow[0] as Vector2) < STRUCK:
		node.show_blow(_blow[1] as Vector2, _blow[2] as bool, _blow[3] as float)
	node.show_count(0)
	get_tree().create_timer(BURIAL_TIME, false).timeout.connect(node.queue_free)


func _place_at(point: Vector2) -> Vector3:
	return MapSpace.to_scene(point) + Vector3.UP * maxf(_ground.call(point) as float, 0.0)


## Null s'ils sont à bord ou hors de vue.
func node_for(soldiers_id: int) -> SoldiersNode:
	return _nodes.get(soldiers_id)


func _add(soldiers: Soldiers, place: Vector3) -> void:
	var node: SoldiersNode = SOLDIERS_SCENE.instantiate()
	add_child(node)
	node.position = place
	node.dug_rise = _dug_rise
	node.set_unit(soldiers.faction, soldiers.weapon)
	node.show_count(soldiers.count, true)
	var bar: HullBar = BAR_SCENE.instantiate()
	bar.position.y = BAR_HEIGHT
	bar.scale = Vector3.ONE * BAR_SCALE
	node.add_child(bar)
	SignScale.follow(node, [bar], HEIGHT)
	_nodes[soldiers.id] = node
	_bars[soldiers.id] = bar
