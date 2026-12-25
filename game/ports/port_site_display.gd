class_name PortSiteDisplay
extends Node3D
## Emplacements encore libres, et progression des ports en cours de fondation.

const SITE_SCENE: PackedScene = preload("res://game/ports/port_site_node.tscn")

var _nodes: Dictionary[int, Node3D] = {}


func show_view(view: PlayerView) -> void:
	var founding_time: float = view.balance().port_founding_time
	for site_id: int in _nodes.keys():
		if not view.port_sites.has(site_id):
			_nodes[site_id].queue_free()
			_nodes.erase(site_id)
	for site: PortSite in view.port_sites.values():
		if not _nodes.has(site.id):
			var node: Node3D = SITE_SCENE.instantiate()
			node.position = MapSpace.to_scene(site.position)
			var camp: Node3D = FactionModels.create(FactionModels.PORT_SITE)
			camp.scale = Vector3.ONE * ModelScale.BUILDING
			node.add_child(camp)
			SignScale.follow(node, [node.get_node("Ring"), node.get_node("Label")])
			add_child(node)
			_nodes[site.id] = node
		var label: Label3D = _nodes[site.id].get_node("Label")
		label.visible = site.is_reserved()
		if site.is_reserved():
			label.text = "%s\nFondation %d %%" % [
				FactionNames.PLURAL[view.players[site.founder_id].faction],
				floori(100.0 * (1.0 - site.founding_time_left / founding_time)),
			]


## Cache ce que le joueur n'a pas encore découvert. `is_known` répond pour un point de la carte.
func show_known(is_known: Callable) -> void:
	for node: Node3D in _nodes.values():
		node.visible = is_known.call(MapSpace.to_map(node.position))


func node_for(site_id: int) -> Node3D:
	return _nodes.get(site_id)
