class_name PortGun
extends RefCounted
## Un canon visible d'un port : sa place, la direction qu'il garde et l'arc où il tire. Les
## mêmes places que les repères `gun` des modèles.

## Canons de la petite tour du quai, du Fort niveau par niveau puis de ses deux batteries de
## « Grand fort », et de la Tour niveau par niveau. En mètres depuis le milieu du modèle : vers
## l'avant, puis à droite pour qui regarde devant, et le cap du canon, vu de l'avant.
const MOUNTS: Dictionary[int, Array] = {
	Building.NONE: [Vector3(0.7, -4.75, 0.0)],
	Building.FORT: [
		Vector3(3.75, 0.0, 0.0), Vector3(5.0, 4.75, 0.7), Vector3(5.0, -4.75, -0.7),
		Vector3(-4.85, -4.95, -2.36), Vector3(-4.85, 4.95, 2.36),
	],
	Building.TOWER: [
		Vector3(0.85, 0.0, 0.0), Vector3(0.0, 2.1, PI / 2.0), Vector3(0.0, -2.1, -PI / 2.0),
		Vector3(-2.2, 0.0, PI), Vector3(1.95, 0.0, 0.0),
	],
}
const GRAND_FORT: Array[Vector3] = [Vector3(0.0, -4.55, -PI / 2.0), Vector3(0.0, 4.55, PI / 2.0)]

## Bâtiment qui le porte, `Building.NONE` pour la petite tour, et son rang parmi ses canons.
var building: int
var index: int
var place: Vector2
var bearing: float


## Tous les canons de ce port. Vide : il ne tire pas.
static func all_of(map: SeaMap, port: Port, balance: Balance) -> Array[PortGun]:
	var guns: Array[PortGun] = []
	var batteries: Dictionary[int, int] = port.batteries(balance)
	for building: int in batteries:
		var slot: int = port.buildings.find(building)
		var center: Vector2 = port.position if slot < 0 else port.building_places[slot]
		var front: float = (
			map.port_plan(port.position).shore.sea().angle() if slot < 0
			else Doorway.heading_of(map, building, center, port.building_turns[slot])
		)
		guns.append_array(on(
			building, center, front, port.building_level(building), batteries[building]
		))
	return guns


## Les `count` canons d'un bâtiment de ce niveau, tourné vers `front`.
static func on(
	p_building: int, center: Vector2, front: float, level: int, count: int
) -> Array[PortGun]:
	var mounts: Array = MOUNTS[p_building]
	if p_building == Building.FORT:
		mounts = mounts.slice(0, level) + GRAND_FORT
	var guns: Array[PortGun] = []
	for rank: int in mini(count, mounts.size()):
		var mount: Vector3 = mounts[rank]
		var gun := PortGun.new()
		gun.building = p_building
		gun.index = rank
		gun.place = center + Vector2(mount.x, mount.y).rotated(front) * PortWing.METRE
		gun.bearing = wrapf(front + mount.z, -PI, PI)
		guns.append(gun)
	return guns


## Ce point est à portée, dans l'arc devant ce canon.
func covers(balance: Balance, point: Vector2) -> bool:
	return place.distance_to(point) <= balance.port_cannon_range and absf(
		angle_difference(bearing, place.angle_to_point(point))
	) <= balance.port_cannon_arc / 2.0 + 0.0001
