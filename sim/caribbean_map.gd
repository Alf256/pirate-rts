class_name CaribbeanMap
extends RefCounted
## Des Caraïbes simplifiées. Les îles gardent la place de récolter autour des ports.
## La carte est dessinée en petit, puis agrandie par `_enlarge`.

## De ce dessin à la carte jouée. Les îles gagnent en plus une bande de terre tout
## autour, et les gisements restent plus près de leur port.
const SCALE: float = 2.25
const WIDER_SHORE: float = 20.0
const DEPOSIT_SCALE: float = 1.5
const PLAIN_SCALE: float = 1.5
## Au large d'un port de départ.
const START_DISTANCE: float = 26.0
## Place gardée libre autour d'un gisement, avec son troupeau.
const DEPOSIT_ROOM: float = 13.0
const PLAIN_PASSES: int = 12
## Une carrière ou une mine a une paroi derrière elle : milieu et rayon de la paroi,
## terre qu'il lui faut, et distances au port où la chercher.
const ROCK_MIDDLE: float = 32.0
const ROCK_RADIUS: float = 26.0
const ROCK_LAND: float = 48.0
const NEAREST_ROCK: float = 52.0
const FARTHEST_ROCK: float = 84.0
const ROCK_TRIES: int = 36
## Part de cette terre qui suffit, si rien de mieux n'existe autour du port.
const ROCK_SHARES: Array[float] = [1.0, 0.75, 0.5]
## Écarts à l'axe de la caméra, qui voit toujours la face de la paroi.
## D'abord vers la droite de l'écran : la paroi est au soleil et se voit de trois quarts.
const ROCK_SWINGS: Array[float] = [
	0.7, 0.9, 0.5, 0.3, 1.1, 0.0, -0.3, -0.7, -1.0, 1.25, -1.25,
]


## Toujours la même : ses reliefs et sa forêt ne se calculent qu'une fois.
static var _map: SeaMap


static func create() -> SeaMap:
	if _map == null:
		_map = _draw()
	return _map


static func _draw() -> SeaMap:
	var map := SeaMap.new()
	map.bounds = Rect2(-600, -520, 1200, 1040)
	map.has_weather = true
	map.has_derelicts = true
	map.islands = [
		# Presqu'île du nord-ouest
		PackedVector2Array([
			Vector2(-520, -572), Vector2(-370, -572), Vector2(-367, -533), Vector2(-362, -494),
			Vector2(-362, -455), Vector2(-350, -417), Vector2(-345, -377), Vector2(-354, -350),
			Vector2(-355, -322), Vector2(-385, -332), Vector2(-387, -369), Vector2(-405, -403),
			Vector2(-421, -430), Vector2(-440, -455), Vector2(-477, -468), Vector2(-515, -474),
			Vector2(-521, -507), Vector2(-521, -539),
		]),
		# Côte ouest
		PackedVector2Array([
			Vector2(-640, -156), Vector2(-600, -164), Vector2(-560, -166), Vector2(-532, -156),
			Vector2(-505, -143), Vector2(-498, -111), Vector2(-498, -78), Vector2(-512, -49),
			Vector2(-520, -17), Vector2(-530, 13), Vector2(-530, 46), Vector2(-520, 78),
			Vector2(-482, 87), Vector2(-450, 110), Vector2(-443, 142), Vector2(-425, 169),
			Vector2(-425, 209), Vector2(-440, 246), Vector2(-440, 286), Vector2(-423, 315),
			Vector2(-411, 347), Vector2(-395, 377), Vector2(-358, 404), Vector2(-320, 429),
			Vector2(-289, 415), Vector2(-255, 413), Vector2(-231, 399), Vector2(-215, 377),
			Vector2(-182, 380), Vector2(-150, 370), Vector2(-120, 390), Vector2(-102, 413),
			Vector2(-95, 442), Vector2(-73, 432), Vector2(-50, 422), Vector2(-12, 412),
			Vector2(20, 390), Vector2(66, 384), Vector2(110, 400), Vector2(153, 381),
			Vector2(200, 384), Vector2(228, 400), Vector2(260, 410), Vector2(290, 422),
			Vector2(333, 439), Vector2(380, 442), Vector2(403, 466), Vector2(430, 488),
			Vector2(441, 529), Vector2(445, 572), Vector2(-640, 572),
		]),
		# Grande île de l'ouest
		PackedVector2Array([
			Vector2(-526, -217), Vector2(-500, -237), Vector2(-481, -263), Vector2(-439, -272),
			Vector2(-396, -272), Vector2(-357, -249), Vector2(-312, -243), Vector2(-275, -218),
			Vector2(-234, -204), Vector2(-195, -196), Vector2(-162, -175), Vector2(-143, -142),
			Vector2(-169, -135), Vector2(-195, -126), Vector2(-227, -136), Vector2(-260, -146),
			Vector2(-280, -164), Vector2(-299, -185), Vector2(-341, -197), Vector2(-383, -211),
			Vector2(-419, -215), Vector2(-455, -217), Vector2(-480, -210), Vector2(-500, -194),
		]),
		# Grande île du centre
		PackedVector2Array([
			Vector2(-101, -164), Vector2(-71, -184), Vector2(-38, -196), Vector2(-4, -199),
			Vector2(28, -196), Vector2(60, -186), Vector2(101, -172), Vector2(137, -150),
			Vector2(152, -130), Vector2(170, -112), Vector2(142, -101), Vector2(116, -88),
			Vector2(85, -83), Vector2(53, -84), Vector2(34, -66), Vector2(11, -52),
			Vector2(-24, -80), Vector2(-70, -85), Vector2(-115, -74), Vector2(-122, -98),
			Vector2(-89, -107), Vector2(-59, -122), Vector2(-79, -144),
		]),
		# Île du sud-ouest
		PackedVector2Array([
			Vector2(-269, -3), Vector2(-241, -17), Vector2(-211, -28), Vector2(-178, -26),
			Vector2(-146, -14), Vector2(-124, 18), Vector2(-153, 29), Vector2(-182, 39),
			Vector2(-214, 27), Vector2(-248, 30),
		]),
		# Île de l'est
		PackedVector2Array([
			Vector2(217, -101), Vector2(242, -114), Vector2(269, -118), Vector2(299, -109),
			Vector2(329, -101), Vector2(337, -67), Vector2(303, -58), Vector2(269, -52),
			Vector2(245, -60), Vector2(220, -64),
		]),
		# Repaire du centre
		PackedVector2Array([
			Vector2(33, 115), Vector2(55, 96), Vector2(76, 77), Vector2(107, 82), Vector2(139, 84),
			Vector2(153, 106), Vector2(161, 132), Vector2(138, 149), Vector2(122, 174),
			Vector2(90, 171), Vector2(59, 166), Vector2(50, 138),
		]),
		# Îlots de l'ouest
		PackedVector2Array([
			Vector2(-408, -2), Vector2(-387, -18), Vector2(-363, -29), Vector2(-343, -11),
			Vector2(-318, -2), Vector2(-336, 37), Vector2(-363, 37), Vector2(-390, 41),
			Vector2(-398, 19),
		]),
		PackedVector2Array([
			Vector2(-140, 164), Vector2(-114, 150), Vector2(-86, 142), Vector2(-70, 164),
			Vector2(-47, 178), Vector2(-59, 200), Vector2(-72, 221), Vector2(-98, 214),
			Vector2(-126, 214), Vector2(-131, 188),
		]),
		# Bancs du nord
		PackedVector2Array([
			Vector2(-286, -429), Vector2(-263, -443), Vector2(-239, -456), Vector2(-204, -431),
			Vector2(-184, -392), Vector2(-179, -357), Vector2(-175, -321), Vector2(-197, -312),
			Vector2(-221, -314), Vector2(-240, -342), Vector2(-267, -364), Vector2(-284, -394),
		]),
		PackedVector2Array([
			Vector2(-130, -356), Vector2(-102, -364), Vector2(-75, -375), Vector2(-47, -338),
			Vector2(-10, -310), Vector2(-21, -285), Vector2(-38, -264), Vector2(-73, -271),
			Vector2(-103, -292), Vector2(-109, -327),
		]),
		PackedVector2Array([
			Vector2(38, -307), Vector2(71, -313), Vector2(103, -325), Vector2(129, -306),
			Vector2(149, -279), Vector2(127, -257), Vector2(108, -233), Vector2(80, -245),
			Vector2(49, -251), Vector2(50, -280),
		]),
		# Arc des petites îles, face à l'Europe
		PackedVector2Array([
			Vector2(333, -195), Vector2(357, -200), Vector2(376, -213), Vector2(396, -199),
			Vector2(413, -182), Vector2(406, -158), Vector2(389, -139), Vector2(365, -138),
			Vector2(343, -149), Vector2(338, -172),
		]),
		PackedVector2Array([
			Vector2(384, -82), Vector2(426, -95), Vector2(438, -71), Vector2(458, -54),
			Vector2(444, -32), Vector2(434, -8), Vector2(410, -11), Vector2(389, -21),
			Vector2(381, -51),
		]),
		PackedVector2Array([
			Vector2(405, 52), Vector2(446, 39), Vector2(461, 60), Vector2(472, 83),
			Vector2(458, 106), Vector2(450, 131), Vector2(409, 116), Vector2(406, 84),
		]),
		PackedVector2Array([
			Vector2(365, 181), Vector2(405, 166), Vector2(418, 188), Vector2(430, 209),
			Vector2(418, 233), Vector2(402, 255), Vector2(365, 240), Vector2(368, 211),
		]),
		PackedVector2Array([
			Vector2(301, 311), Vector2(331, 294), Vector2(366, 293), Vector2(389, 312),
			Vector2(403, 339), Vector2(383, 363), Vector2(371, 391), Vector2(341, 381),
			Vector2(310, 376), Vector2(299, 345),
		]),
	]
	# Dans l'ordre : deux marchands, puis les pirates.
	map.start_ports = _on_coast(map, [Vector2(-119, -88), Vector2(5, 396), Vector2(98, 81)])
	map.start_positions = [Vector2(-142, -82), Vector2(-4, 372), Vector2(102, 57)]
	map.port_sites = _on_coast(map, [
		Vector2(-351, -358),
		Vector2(-498, -112),
		Vector2(-425, 195),
		Vector2(-396, -272),
		Vector2(-228, -136),
		Vector2(-195, 34),
		Vector2(-363, 37),
		Vector2(-94, 215),
		Vector2(-150, 370),
		Vector2(-180, -364),
		Vector2(-18, -291),
		Vector2(146, -282),
		Vector2(85, -177),
		Vector2(269, -52),
		Vector2(146, 384),
		Vector2(338, -170),
		Vector2(381, -50),
		Vector2(406, 83),
		Vector2(368, 211),
		Vector2(299, 342),
	])
	# Chaque port en a deux ou trois à portée, dont une ressource qui s'exporte. Aucun
	# n'est à portée d'un autre port.
	# Le bois vient des arbres : voir `Forest`.
	_add_deposits(map, Goods.FOOD, [
		Vector2(-101, -75), Vector2(53, 408), Vector2(70, 113), Vector2(-522, -72),
		Vector2(-477, 203), Vector2(-440, -259), Vector2(-343, 9), Vector2(-194, 398),
		Vector2(-216, -404), Vector2(94, -302), Vector2(65, -137), Vector2(249, -96),
		Vector2(425, -34), Vector2(396, 191), Vector2(351, 338), Vector2(-48, -314),
	])
	_add_deposits(map, Goods.STONE, [
		Vector2(-80, -96), Vector2(-12, 432), Vector2(131, 94), Vector2(-367, -397),
		Vector2(-452, 222), Vector2(-187, -147), Vector2(-157, 5), Vector2(-210, -341),
		Vector2(100, -142), Vector2(439, 64),
	])
	_add_deposits(map, Goods.GOLD, [
		Vector2(17, 428), Vector2(134, 121), Vector2(-379, -378), Vector2(-388, -236),
		Vector2(-219, 2), Vector2(-114, 191), Vector2(-220, -368), Vector2(-58, -287),
		Vector2(293, -88), Vector2(378, -190), Vector2(430, 111), Vector2(323, 362),
	])
	_add_deposits(map, Goods.FURS, [
		Vector2(-62, -97), Vector2(-554, -112), Vector2(-461, 159), Vector2(-260, -180),
		Vector2(-175, 2), Vector2(-66, 183), Vector2(-130, 414), Vector2(98, -266),
		Vector2(37, -165), Vector2(174, 412), Vector2(366, -158), Vector2(454, 83),
		Vector2(396, 231),
	])
	_add_deposits(map, Goods.SPICES, [
		Vector2(-533, -132), Vector2(-387, 5), Vector2(-165, 405), Vector2(111, -287),
		Vector2(136, 421), Vector2(416, -70), Vector2(329, 319),
	])
	map.plains = [
		Plain.create(Vector2(-419, -505), 30.0),
		Plain.create(Vector2(-389, -436), 22.0),
		Plain.create(Vector2(-510, 440), 60.0),
		Plain.create(Vector2(-555, 158), 45.0),
		Plain.create(Vector2(-210, 485), 50.0),
		Plain.create(Vector2(100, 480), 45.0),
		Plain.create(Vector2(300, 500), 45.0),
		Plain.create(Vector2(-211, -170), 20.0),
		Plain.create(Vector2(-322, -218), 18.0),
		Plain.create(Vector2(-466, -239), 17.0),
		Plain.create(Vector2(-8, -130), 40.0),
		Plain.create(Vector2(88, -112), 20.0),
		Plain.create(Vector2(-197, -7), 14.0),
		Plain.create(Vector2(268, -82), 14.0),
		Plain.create(Vector2(108, 110), 16.0),
		Plain.create(Vector2(-363, -5), 12.0),
		Plain.create(Vector2(-89, 187), 14.0),
		Plain.create(Vector2(-253, -411), 24.0),
		Plain.create(Vector2(-85, -339), 20.0),
		Plain.create(Vector2(74, -280), 18.0),
		Plain.create(Vector2(387, -168), 14.0),
		Plain.create(Vector2(408, -47), 12.0),
		Plain.create(Vector2(432, 87), 12.0),
		Plain.create(Vector2(407, 211), 13.0),
		Plain.create(Vector2(359, 362), 16.0),
	]
	_enlarge(map)
	return map


static func _enlarge(map: SeaMap) -> void:
	map.bounds = Rect2(map.bounds.position * SCALE, map.bounds.size * SCALE)
	var ports: PackedVector2Array = map.all_ports()
	for index: int in map.islands.size():
		var outline: PackedVector2Array = Transform2D().scaled(Vector2.ONE * SCALE) * map.islands[index]
		map.islands[index] = Geometry2D.offset_polygon(
			outline, WIDER_SHORE, Geometry2D.JOIN_MITER
		)[0]
	for plain: Plain in map.plains:
		plain.position *= SCALE
		plain.radius *= PLAIN_SCALE
	map.start_ports = _on_coast(map, _scaled(map.start_ports))
	map.port_sites = _on_coast(map, _scaled(map.port_sites))
	var moved: PackedVector2Array = map.all_ports()
	for deposit: Deposit in map.deposits:
		var nearest: int = 0
		for index: int in ports.size():
			if deposit.position.distance_to(ports[index]) < deposit.position.distance_to(ports[nearest]):
				nearest = index
		deposit.position = moved[nearest] + (deposit.position - ports[nearest]) * DEPOSIT_SCALE
	for deposit: Deposit in map.deposits:
		if deposit.goods in Deposit.IN_THE_ROCK:
			_lean_on_rock(map, deposit)
	for plain: Plain in map.plains:
		_make_room(map, plain)
	for index: int in map.start_ports.size():
		var port: Vector2 = map.start_ports[index]
		map.start_positions[index] = port + map.seaward(port).normalized() * START_DISTANCE


## Écarte cette plaine des ports et des gisements, qui n'ont pas bougé autant qu'elle.
static func _make_room(map: SeaMap, plain: Plain) -> void:
	for _pass: int in PLAIN_PASSES:
		for port: Vector2 in map.all_ports():
			_push(plain, port, Relief.PORT_RADIUS + 1.0)
		for deposit: Deposit in map.deposits:
			_push(plain, deposit.position, DEPOSIT_ROOM)
			if deposit.rock != Vector2.ZERO:
				_push(plain, deposit.position + deposit.rock * ROCK_MIDDLE, ROCK_RADIUS)


## Déplace ce gisement autour de son port, le moins possible, jusqu'à un endroit où une
## paroi peut se dresser derrière lui.
static func _lean_on_rock(map: SeaMap, deposit: Deposit) -> void:
	var port: Vector2 = map.all_ports()[0]
	for other: Vector2 in map.all_ports():
		if other.distance_to(deposit.position) < port.distance_to(deposit.position):
			port = other
	var from: Vector2 = deposit.position - port
	for share: float in ROCK_SHARES:
		for swing: float in ROCK_SWINGS:
			var rock: Vector2 = Relief.AWAY_FROM_CAMERA.rotated(swing)
			for attempt: int in ROCK_TRIES:
				# À gauche, à droite, de plus en plus loin de sa première place.
				var side: int = 1 if attempt % 2 == 0 else -1
				var towards: Vector2 = from.rotated(TAU / ROCK_TRIES * ceili(attempt / 2.0) * side)
				for distance: float in [from.length(), NEAREST_ROCK, 62.0, 72.0, FARTHEST_ROCK]:
					var place: Vector2 = port + towards.normalized() * distance
					if _has_rock_room(map, deposit, port, place, rock, share):
						deposit.position = place
						deposit.rock = rock
						return


static func _has_rock_room(
	map: SeaMap, deposit: Deposit, port: Vector2, place: Vector2, rock: Vector2,
	share: float
) -> bool:
	# Personne n'a à passer derrière la paroi.
	if place.direction_to(port).dot(rock) > (0.15 if share > 0.5 else 0.35):
		return false
	var middle: Vector2 = place + rock * ROCK_MIDDLE
	for step: int in 8:
		var around: Vector2 = Vector2.from_angle(TAU * step / 8.0)
		if not (
			map.is_land(place + around * DEPOSIT_ROOM)
			and map.is_land(middle + around * ROCK_RADIUS * 0.8 * share)
			# Sans cette terre, la paroi cacherait la mer qui est derrière.
			and map.is_land(middle + Relief.AWAY_FROM_CAMERA * ROCK_LAND * share * (step + 1) / 8.0)
		):
			return false
	for other: Vector2 in map.all_ports():
		if other.distance_to(middle) < (ROCK_RADIUS + Relief.PORT_RADIUS) * maxf(share, 0.75):
			return false
	for other: Deposit in map.deposits:
		if other != deposit and (
			other.position.distance_to(middle) < (ROCK_RADIUS + DEPOSIT_ROOM) * share
			or other.position.distance_to(place) < DEPOSIT_ROOM * 2.5
			or _is_in_the_way(other, place, port, share)
		):
			return false
	return true


## Vrai si la paroi de ce gisement couvre cet endroit, ou son chemin vers le port.
static func _is_in_the_way(other: Deposit, place: Vector2, port: Vector2, share: float) -> bool:
	if other.rock == Vector2.ZERO:
		return false
	var middle: Vector2 = other.position + other.rock * ROCK_MIDDLE
	return middle.distance_to(
		Geometry2D.get_closest_point_to_segment(middle, place, port)
	) < (ROCK_RADIUS + DEPOSIT_ROOM) * share


static func _push(plain: Plain, place: Vector2, room: float) -> void:
	var missing: float = plain.radius + room - plain.position.distance_to(place)
	if missing > 0.0:
		plain.position += place.direction_to(plain.position) * missing


static func _scaled(points: Array[Vector2]) -> Array[Vector2]:
	var scaled: Array[Vector2] = []
	for point: Vector2 in points:
		scaled.append(point * SCALE)
	return scaled


static func _on_coast(map: SeaMap, points: Array[Vector2]) -> Array[Vector2]:
	var placed: Array[Vector2] = []
	for point: Vector2 in points:
		placed.append(map.closest_coast_point(point))
	return placed


static func _add_deposits(map: SeaMap, goods: int, points: Array[Vector2]) -> void:
	for point: Vector2 in points:
		map.deposits.append(Deposit.create(goods, point))
