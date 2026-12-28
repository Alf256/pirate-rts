class_name CombatDisplay
extends Node3D
## Montre les tirs, les naufrages et les captures. Chaque effet vit seul : quand l'événement
## arrive, le navire concerné peut déjà avoir disparu de la vue.

## Au-dessus de la chance affichée sur la cible, en pixels du texte.
const REPELLED_OFFSET: float = 260.0

var _ground: Callable
## Tourne et fait fumer un canon du port et donne sa bouche, ou `null` : port, bâtiment, rang, cible.
var _fire_gun: Callable
## Bouches des canons d'un navire : son numéro, un côté, et combien tirent.
var _muzzles: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(
	ground: Callable, fire_gun: Callable = Callable(), muzzles: Callable = Callable()
) -> void:
	_ground = ground
	_fire_gun = fire_gun
	_muzzles = muzzles


func show_event(event: MatchEvent) -> void:
	match event.type:
		BroadsideSystem.FIRED:
			var flank: Vector2 = event.data["flank"]
			add_child(BroadsideEffect.create_smoke(
				_muzzles_of(event, flank, event.data["count"] as int), flank
			))
		BroadsideSystem.LANDED:
			_show_landing(event)
		PortCannonSystem.FIRED:
			_show_port_shot(event)
		WhaleRamSystem.RAMMED:
			add_child(ImpactEffect.create(event.data["position"] as Vector2, true))
		BuildingRepairSystem.DESTROYED:
			add_child(CollapseEffect.create(event.data["position"] as Vector2, _ground))
		SinkingSystem.SUNK:
			add_child(SinkingEffect.create(
				event.data["position"] as Vector2,
				event.data["heading"] as float,
				event.data["type"] as int,
				event.data["faction"] as int,
				event.data["ship_class"] as int,
				event.data.get("broadside", {} as Dictionary[int, int]) as Dictionary
			))
		BoardingSystem.CAPTURED:
			add_child(PointsEffect.create(
				event.data["position"] as Vector2, event.data["points"] as int, "Abordé !"
			))
		BoardingSystem.FAILED:
			var effect := PointsEffect.create(event.data["position"] as Vector2, 0, "Repoussé !")
			effect.offset.y = REPELLED_OFFSET
			add_child(effect)
		FoundingSystem.FOUNDED, TradingPostSystem.SHIPPED, VoyageSystem.EXPORTED, \
		ExchangeSystem.SOLD, WhalingSystem.CAUGHT, QuestSystem.COMPLETED, \
		CompanySystem.SOLD, SmugglerSystem.SOLD, TreasureFleetSystem.SOLD, FeastSystem.ENDED:
			add_child(PointsEffect.create(
				event.data["position"] as Vector2, event.data["points"] as int
			))


## Un boulet par canon, depuis la bouche de ce canon.
func _show_port_shot(event: MatchEvent) -> void:
	var place: Vector2 = event.data["from"]
	var target: Vector2 = event.data["to"]
	var building: int = event.data.get("building", Building.NONE)
	var muzzle: Variant = null
	if _fire_gun.is_valid():
		muzzle = _fire_gun.call(event.data["port_id"], building, event.data["gun"], target)
	if muzzle == null:
		muzzle = MapSpace.to_scene(place) + Vector3.UP * (
			(_ground.call(place) as float) + VolleyEffect.PORT_GUNS_HEIGHT
		)
	add_child(VolleyEffect.create_from_gun(
		muzzle as Vector3, target, building == Building.FORT, _ground.call(target) as float
	))


## Une bouche par boulet. Un navire que l'écran ne montre pas encore tire de tout son flanc.
func _muzzles_of(event: MatchEvent, direction: Vector2, count: int) -> PackedVector3Array:
	if _muzzles.is_valid():
		var places: PackedVector3Array = _muzzles.call(event.data["ship_id"], direction, count)
		if places.size() == count:
			return places
	return BroadsideEffect.along_flank(event.data["from"] as Vector2, direction, count)


## Un boulet par canon. Sans l'origine du tir, seulement les gerbes et les éclats.
func _show_landing(event: MatchEvent) -> void:
	var places: PackedVector2Array = event.data["places"]
	var hits: PackedByteArray = event.data["hits"]
	if event.data["target_id"] < 0:
		# Une baleine : une gerbe là où le boulet la touche, pas d'éclats de bois.
		hits = hits.duplicate()
		hits.fill(0)
	if event.data.has("from"):
		var target: Vector2 = event.data["position"]
		var aim: Vector2 = (event.data["from"] as Vector2).direction_to(target)
		add_child(BroadsideEffect.create(
			_muzzles_of(event, aim, places.size()), aim, places, hits,
			event.data["chained"] as PackedByteArray
		))
		return
	for index: int in places.size():
		add_child(ImpactEffect.create_ball(
			places[index], hits[index] == 1,
			BroadsideEffect.FLIGHT_TIME + BroadsideEffect.shot_delay(index)
		))
