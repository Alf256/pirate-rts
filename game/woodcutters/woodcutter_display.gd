class_name WoodcutterDisplay
extends Node3D
## Les bûcherons de chaque scierie que le joueur connaît. Un décor : personne ne les commande.

var _map: SeaMap = SeaMap.open_sea()
var _ground: Callable
var _sight: Callable
var _falling: Callable
var _crews: Dictionary[Vector2, WoodcutterCrew] = {}
var _owners: Dictionary[Vector2, int] = {}


## `ground` donne la hauteur du sol en un point de la carte. `sight` dit si le joueur voit un
## point : personne ne se montre ailleurs. `falling` donne l'arbre qui tombe, ou null.
func setup(
	map: SeaMap, ground: Callable, sight: Callable = Callable(), falling: Callable = Callable()
) -> void:
	_map = map
	_ground = ground
	_sight = sight
	_falling = falling


func show_view(view: PlayerView) -> void:
	var is_rest: bool = not DayCycle.is_work_time(view.balance(), view.time)
	var standing: Dictionary[Vector2, bool] = {}
	for port: Port in view.ports.values():
		for index: int in port.buildings.size():
			if port.buildings[index] != Building.SAWMILL:
				continue
			var place: Vector2 = port.building_places[index]
			standing[place] = true
			if _owners.get(place, port.owner_id) != port.owner_id:
				_dismiss(place)
			var trees: PackedInt32Array = view.fellings.get(place, PackedInt32Array())
			if not _crews.has(place):
				_hire(place, port, index, view)
				_crews[place].start(trees, is_rest)
			_crews[place].show_trees(trees, is_rest)
	for place: Vector2 in _crews.keys():
		if not standing.has(place):
			_dismiss(place)


func crew_at(place: Vector2) -> WoodcutterCrew:
	return _crews.get(place)


func _hire(place: Vector2, port: Port, index: int, view: PlayerView) -> void:
	var crew := WoodcutterCrew.new()
	add_child(crew)
	crew.setup(_map, _ground, _sight, _falling)
	crew.live_in(
		view.players[port.owner_id].faction,
		Doorway.of_building(_map, port, index, view.balance())[0], place
	)
	_crews[place] = crew
	_owners[place] = port.owner_id


func _dismiss(place: Vector2) -> void:
	_crews[place].queue_free()
	_crews.erase(place)
	_owners.erase(place)
