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
	show_sources(material_override as ShaderMaterial, sources())


## Position sur la carte et portée de vue de chaque navire et port du joueur.
func sources() -> PackedVector3Array:
	var found: PackedVector3Array = _port_sources.duplicate()
	for ship_id: int in _own_ship_ids:
		var shown: Vector3 = _fleet.node_for(ship_id).position
		found.append(Vector3(shown.x, shown.z, _balance.ship_vision))
	return found


## Donne à un shader de brouillard ce que le joueur voit.
static func show_sources(material: ShaderMaterial, seen: PackedVector3Array) -> void:
	var padded: PackedVector3Array = seen.duplicate()
	padded.resize(MAX_SOURCES)
	material.set_shader_parameter(&"sources", padded)
	material.set_shader_parameter(&"source_count", mini(seen.size(), MAX_SOURCES))
