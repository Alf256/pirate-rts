class_name VoyageMarkers
extends Node3D
## Bouées aux points de retour des navires du joueur, avec le temps restant.

const MARKER_SCENE: PackedScene = preload("res://game/voyages/voyage_marker.tscn")

var _markers: Dictionary[int, Node3D] = {}


func show_view(view: PlayerView) -> void:
	for ship_id: int in _markers.keys():
		if not view.voyages.has(ship_id):
			_markers[ship_id].queue_free()
			_markers.erase(ship_id)
	for voyage: Voyage in view.voyages.values():
		if not _markers.has(voyage.ship.id):
			var created: Node3D = MARKER_SCENE.instantiate()
			add_child(created)
			SignScale.follow(created, [created.get_node("Buoy"), created.get_node("Ring"), created.get_node("Label")])
			_markers[voyage.ship.id] = created
		var marker: Node3D = _markers[voyage.ship.id]
		marker.position = MapSpace.to_scene(voyage.return_point)
		(marker.get_node("Label") as Label3D).text = "Retour %s" % Countdown.text(voyage.time_left)
