class_name Lighthouse
extends RefCounted
## Ce qui éclaire la nuit : le phare, un par port, et le feu de port, une amélioration du
## port. `LightSystem` les nourrit d'huile. Le phare des naufrageurs est celui des pirates :
## il ralentit aussi les navires ennemis, éteint ou non.


## Rang du phare de ce port, ou -1.
static func index_in(port: Port) -> int:
	for index: int in port.buildings.size():
		if Building.is_lighthouse(port.buildings[index]):
			return index
	return -1


static func is_in(port: Port) -> bool:
	return index_in(port) >= 0


## Place sur la carte du phare de ce port, puis sa portée, qui vaut 0 s'il n'en a pas ou
## s'il est éteint.
static func light_of(balance: Balance, port: Port) -> Vector3:
	var index: int = index_in(port)
	if index < 0 or port.is_light_out:
		return Vector3.ZERO
	var place: Vector2 = port.building_places[index]
	return Vector3(place.x, place.y, balance.lighthouse_vision[port.building_levels[index] - 1])


## Vrai si le phare de ce port éclaire ce point. `beyond` s'ajoute à sa portée.
static func is_lit(balance: Balance, port: Port, point: Vector2, beyond: float = 0.0) -> bool:
	var light: Vector3 = light_of(balance, port)
	return light.z > 0.0 and Vector2(light.x, light.y).distance_to(point) <= light.z + beyond


## Portée de vue du port lui-même. `share` : ce que la nuit en laisse. Son feu la garde
## entière.
static func port_vision(balance: Balance, port: Port, share: float) -> float:
	var is_kept: bool = port.has_harbour_light and not port.is_harbour_light_out
	return balance.port_vision * (1.0 if is_kept else share)


## Vrai si le phare des naufrageurs d'un ennemi ralentit ce navire. Deux phares ne le
## ralentissent pas davantage.
static func is_slowed(balance: Balance, ports: Dictionary[int, Port], ship: Ship) -> bool:
	return ports.values().any(func(port: Port) -> bool:
		var index: int = port.buildings.find(Building.WRECKERS_LIGHT)
		return port.owner_id != ship.owner_id and index >= 0 and (
			port.building_places[index].distance_to(ship.position)
			<= balance.wreckers_light_range[port.building_levels[index] - 1]
		)
	)


## Points d'où une lumière brille en ce moment, si c'est la nuit.
static func shining(port: Port) -> PackedVector2Array:
	var places := PackedVector2Array()
	var index: int = index_in(port)
	if index >= 0 and not port.is_light_out:
		places.append(port.building_places[index])
	if port.has_harbour_light and not port.is_harbour_light_out:
		places.append(port.position)
	return places
