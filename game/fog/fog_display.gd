class_name FogDisplay
extends MeshInstance3D
## Assombrit ce que le joueur ne voit pas. Purement visuel : l'hôte n'envoie déjà
## pas les navires cachés.

const MAX_SOURCES: int = 64

var _fleet: FleetDisplay
var _balance := Balance.new()
var _own_ship_ids: Array[int] = []
var _port_sources: PackedVector3Array = []


func setup(fleet: FleetDisplay) -> void:
	_fleet = fleet


func show_view(view: PlayerView) -> void:
	_own_ship_ids.clear()
	for ship: Ship in view.own_ships():
		_own_ship_ids.append(ship.id)
	_port_sources.clear()
	for port: Port in view.own_ports():
		_port_sources.append(Vector3(port.position.x, port.position.y, _balance.port_vision))


## Suit les navires affichés, qui glissent entre deux vues.
func _process(_delta: float) -> void:
	var sources: PackedVector3Array = _port_sources.duplicate()
	for ship_id: int in _own_ship_ids:
		var shown: Vector3 = _fleet.node_for(ship_id).position
		sources.append(Vector3(shown.x, shown.z, _balance.ship_vision))
	var count: int = mini(sources.size(), MAX_SOURCES)
	sources.resize(MAX_SOURCES)
	var material: ShaderMaterial = material_override
	material.set_shader_parameter(&"sources", sources)
	material.set_shader_parameter(&"source_count", count)
