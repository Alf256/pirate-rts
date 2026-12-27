class_name FogDisplay
extends MeshInstance3D
## Couvre d'une carte au trésor ce que le joueur ne voit pas : dessiné à l'encre là où il
## est déjà passé, vierge ailleurs. Purement visuel : l'hôte n'envoie déjà pas les
## navires cachés.

const MAX_SOURCES: int = 64

var _fleet: FleetDisplay
var _balance := Balance.new()
var _own_ship_ids: Array[int] = []
## Portée de jour des navires.
var _ship_vision: float = 0.0
## Ports et soldats à terre, avec leur portée de jour.
var _land_sources: PackedVector3Array = []
## Phares allumés : aussi loin de nuit que de jour.
var _lights: PackedVector3Array = []
var _time: float = 0.0
var _exploration: Exploration
## Ce que le joueur voit en ce moment, comme `sources`.
var _seen: PackedVector3Array = []


func setup(fleet: FleetDisplay, bounds: Rect2, shore: ShoreMap) -> void:
	_fleet = fleet
	_exploration = Exploration.new(bounds)
	shore.show_on(material_override as ShaderMaterial)


func show_view(view: PlayerView) -> void:
	_balance = view.balance()
	_time = view.time
	_own_ship_ids.clear()
	for ship: Ship in view.ships.values():
		if ship.owner_id == view.player_id:
			_own_ship_ids.append(ship.id)
			_ship_vision = _balance.ship_vision_of(ship)
	_land_sources.clear()
	_lights.clear()
	for port: Port in view.own_ports():
		var own := Vector3(port.position.x, port.position.y, _balance.port_vision)
		_land_sources.append(own)
		var light: Vector3 = Lighthouse.light_of(_balance, port)
		if light.z > 0.0:
			_lights.append(light)
	for unit: Soldiers in view.soldiers.values():
		if unit.owner_id == view.player_id and not unit.is_aboard():
			_land_sources.append(Vector3(unit.position.x, unit.position.y, _balance.soldiers_vision))
	_explore(sources())


## Suit les navires affichés, qui glissent entre deux vues, et l'heure, qui resserre le
## bord sans saut.
func _process(delta: float) -> void:
	_time += delta
	_explore(sources())
	show_on(material_override as ShaderMaterial)


## Position sur la carte et portée de vue des navires, des ports et des soldats du joueur.
func sources() -> PackedVector3Array:
	var share: float = DayCycle.vision_share(_balance, _time)
	var found: PackedVector3Array = _lights.duplicate()
	for source: Vector3 in _land_sources:
		found.append(Vector3(source.x, source.y, source.z * share))
	for ship_id: int in _own_ship_ids:
		var shown: Vector3 = _fleet.node_for(ship_id).position
		found.append(Vector3(shown.x, shown.z, _ship_vision * share))
	return found


## Vrai si le joueur a déjà vu cet endroit de la carte.
func is_known(point: Vector2) -> bool:
	return _exploration.is_known(point)


## Donne à un shader de brouillard ce que le joueur voit et ce qu'il a déjà vu.
func show_on(material: ShaderMaterial) -> void:
	var seen: PackedVector3Array = sources()
	var padded: PackedVector3Array = seen.duplicate()
	padded.resize(MAX_SOURCES)
	_exploration.show_on(material)
	material.set_shader_parameter(&"sources", padded)
	material.set_shader_parameter(&"source_count", mini(seen.size(), MAX_SOURCES))


## Vrai si le joueur voit cet endroit en ce moment, à `margin` du bord au moins.
func is_in_sight(point: Vector2, margin: float = 0.0) -> bool:
	for source: Vector3 in _seen:
		if Vector2(source.x, source.y).distance_to(point) < source.z - margin:
			return true
	return false


func _explore(seen: PackedVector3Array) -> void:
	_seen = seen
	for source: Vector3 in seen:
		_exploration.look(Vector2(source.x, source.y), source.z)
