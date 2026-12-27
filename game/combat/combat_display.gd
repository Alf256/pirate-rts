class_name CombatDisplay
extends Node3D
## Montre les tirs, les naufrages et les captures. Chaque effet vit seul : quand l'événement
## arrive, le navire concerné peut déjà avoir disparu de la vue.

## Au-dessus de la chance affichée sur la cible, en pixels du texte.
const REPELLED_OFFSET: float = 260.0

var _ground: Callable
## Tourne et fait fumer un canon du port et donne sa bouche, ou `null` : port, bâtiment, rang, cible.
var _fire_gun: Callable


## `ground` donne la hauteur du sol en un point de la carte.
func setup(ground: Callable, fire_gun: Callable = Callable()) -> void:
	_ground = ground
	_fire_gun = fire_gun


func show_event(event: MatchEvent) -> void:
	match event.type:
		BroadsideSystem.FIRED:
			add_child(BroadsideEffect.create_smoke(
				event.data["from"] as Vector2, event.data["flank"] as Vector2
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
				event.data["ship_class"] as int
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
	if _fire_gun.is_valid():
		muzzle = _fire_gun.call(event.data["port_id"], building, event.data["gun"], target)
	if muzzle == null:
		muzzle = MapSpace.to_scene(place) + Vector3.UP * (
			(_ground.call(place) as float) + VolleyEffect.PORT_GUNS_HEIGHT
		)
	add_child(VolleyEffect.create_from_gun(muzzle as Vector3, target, building == Building.FORT))


## Un boulet par canon. Sans l'origine du tir, seulement les gerbes et les éclats.
func _show_landing(event: MatchEvent) -> void:
	var places: PackedVector2Array = event.data["places"]
	var hits: PackedByteArray = event.data["hits"]
	if event.data["target_id"] < 0:
		# Une baleine : une gerbe là où le boulet la touche, pas d'éclats de bois.
		hits = hits.duplicate()
		hits.fill(0)
	if event.data.has("from"):
		add_child(BroadsideEffect.create(
			event.data["from"] as Vector2, event.data["position"] as Vector2, places, hits
		))
		return
	for index: int in places.size():
		add_child(ImpactEffect.create(places[index], hits[index] == 1, BroadsideEffect.FLIGHT_TIME))
