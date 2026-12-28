class_name WorksiteDisplay
extends Node3D
## Montre les ouvriers des travaux de la vue reçue. Personne ne les commande : ils
## travaillent avec ce que les charrettes apportent, et attendent sinon.

const WORKERS_SCENE: PackedScene = preload("res://game/labourers/labourers_node.tscn")
## De la maison d'une exploitation à ses ouvriers.
const YARD_STEP: float = 3.2

var _map: SeaMap = SeaMap.open_sea()
var _ground: Callable
var _crews: Dictionary[int, LabourersNode] = {}


## `ground` donne la hauteur du sol en un point de la carte.
func setup(map: SeaMap, ground: Callable) -> void:
	_map = map
	_ground = ground


func show_view(view: PlayerView) -> void:
	for site_id: int in _crews.keys():
		if not view.worksites.has(site_id):
			_crews[site_id].queue_free()
			_crews.erase(site_id)
	for site: Worksite in view.worksites.values():
		var spot: Doorway = _spot_of(site, view)
		var place: Vector3 = MapSpace.to_scene(spot.place) + (
			Vector3.UP * maxf(_ground.call(spot.place) as float, 0.0)
		)
		if not _crews.has(site.id):
			var crew: LabourersNode = WORKERS_SCENE.instantiate()
			add_child(crew)
			crew.position = place
			crew.set_faction(view.players[site.owner_id].faction)
			_crews[site.id] = crew
		if site.owner_id == view.player_id and view.faction_of(site.owner_id) == Faction.ISLANDER:
			_crews[site.id].show_hands(
				ceili(site.pace * view.balance().marmosets_at_full_pace)
			)
		if site.is_working:
			_crews[site.id].show_work(place, -spot.outward)
		else:
			_crews[site.id].show_wait(place)


func crew_for(site_id: int) -> LabourersNode:
	return _crews.get(site_id)


## Là où ils se tiennent, dos à leur ouvrage : devant sa porte.
func _spot_of(site: Worksite, view: PlayerView) -> Doorway:
	var balance: Balance = view.balance()
	var port: Port = view.ports[site.port_id]
	if site.goods != Goods.NONE:
		var deposit: Deposit = _map.deposit_for(port.position, balance.harvest_range, site.goods)
		if site.kind == Worksite.Kind.EXPLOITATION:
			return Doorway.create(site.place, port.position - site.place, YARD_STEP)
		return Doorway.create(site.place, deposit.position - site.place, YARD_STEP)
	if site.kind == Worksite.Kind.BUILDING:
		return Doorway.of_site(_map, site.building, site.place, site.turn, balance)[0]
	var index: int = port.building_at(site.place)
	if site.extension != FarmExtension.NONE and index >= 0:
		var spot: ExtensionSpot = FarmDomain.of_building(
			balance, _map, port, [site], index
		).spot_of(site.extension)
		return Doorway.create(spot.place, Vector2.from_angle(Doorway.heading_of(
			_map, port.buildings[index], site.place, port.building_turns[index]
		)), spot.radius())
	if index >= 0:
		return Doorway.of_building(_map, port, index, balance)[0]
	return Doorway.of_port(_map, port.position, balance)[0]
