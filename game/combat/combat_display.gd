class_name CombatDisplay
extends Node3D
## Montre les tirs, les naufrages et les captures. Chaque effet vit seul : quand l'événement
## arrive, le navire concerné peut déjà avoir disparu de la vue.


## Directions où partent les boulets d'un tir large, autour du flanc.
const FAN: Array[float] = [-1.35, -0.7, 0.0, 0.7, 1.35]


var _ground: Callable
## Donne la bouche d'un canon du port, ou `null` : port, bâtiment qui le porte, rang.
var _gun_of: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable, gun_of: Callable = Callable()) -> void:
	_ground = ground
	_gun_of = gun_of


func show_event(event: MatchEvent) -> void:
	match event.type:
		WideShotSystem.FIRED:
			_show_wide_shot(event)
		WideShotSystem.HIT:
			add_child(ImpactEffect.create(
				event.data["position"] as Vector2, true, VolleyEffect.FLIGHT_TIME
			))
		LongShotSystem.FIRED:
			add_child(MuzzleEffect.create(
				event.data["from"] as Vector2, event.data["direction"] as Vector2
			))
		LongShotSystem.LANDED:
			add_child(ImpactEffect.create(
				event.data["position"] as Vector2, event.data["hit"] as bool
			))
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
				event.data["ship_class"] as int
			))
		BoardingSystem.CAPTURED:
			add_child(PointsEffect.create(
				event.data["position"] as Vector2, event.data["points"] as int, "Abordé !"
			))
		FoundingSystem.FOUNDED, TradingPostSystem.SHIPPED, VoyageSystem.EXPORTED, \
		OilUnloadingSystem.SOLD, WhalingSystem.CAUGHT, QuestSystem.COMPLETED, \
		CompanySystem.SOLD, SmugglerSystem.SOLD, TreasureFleetSystem.SOLD:
			add_child(PointsEffect.create(
				event.data["position"] as Vector2, event.data["points"] as int
			))


## Un boulet par canon, depuis la bouche de ce canon.
func _show_port_shot(event: MatchEvent) -> void:
	var place: Vector2 = event.data["from"]
	var target: Vector2 = event.data["to"]
	var building: int = event.data.get("building", Building.NONE)
	var muzzle: Variant = null
	if _gun_of.is_valid():
		muzzle = _gun_of.call(event.data["port_id"], building, event.data["gun"])
	if muzzle == null:
		muzzle = MapSpace.to_scene(place) + Vector3.UP * (
			(_ground.call(place) as float) + VolleyEffect.PORT_GUNS_HEIGHT
		)
	add_child(VolleyEffect.create_from_gun(muzzle as Vector3, target, building == Building.FORT))


func _show_wide_shot(event: MatchEvent) -> void:
	var from: Vector2 = event.data["from"]
	var flank: Vector2 = event.data["flank"]
	var share: float = (event.data["arc"] as float) / PI
	for angle: float in FAN:
		var to: Vector2 = from + flank.rotated(angle * share) * (event.data["range"] as float)
		add_child(VolleyEffect.create_miss(from, to))
