class_name CaribbeanMap
extends RefCounted
## La carte de la première version : des Caraïbes simplifiées.


static func create() -> SeaMap:
	var map := SeaMap.new()
	map.bounds = Rect2(-600, -400, 1200, 800)
	map.has_storms = true
	map.islands = [
		# Presqu'île du nord-ouest
		PackedVector2Array([
			Vector2(-520, -440), Vector2(-370, -440), Vector2(-362, -350), Vector2(-345, -290),
			Vector2(-355, -248), Vector2(-385, -255), Vector2(-405, -310), Vector2(-440, -350),
			Vector2(-515, -365),
		]),
		# Côte ouest
		PackedVector2Array([
			Vector2(-640, -120), Vector2(-560, -128), Vector2(-505, -110), Vector2(-498, -60),
			Vector2(-530, 10), Vector2(-520, 60), Vector2(-450, 85), Vector2(-425, 130),
			Vector2(-440, 220), Vector2(-395, 290), Vector2(-320, 330), Vector2(-255, 318),
			Vector2(-215, 290), Vector2(-150, 285), Vector2(-120, 300), Vector2(-95, 340),
			Vector2(-50, 325), Vector2(20, 300), Vector2(110, 308), Vector2(200, 295),
			Vector2(290, 325), Vector2(380, 340), Vector2(430, 375), Vector2(445, 440),
			Vector2(-640, 440),
		]),
		# Grande île de l'ouest
		PackedVector2Array([
			Vector2(-430, -150), Vector2(-395, -185), Vector2(-330, -192), Vector2(-265, -170),
			Vector2(-205, -140), Vector2(-150, -118), Vector2(-135, -92), Vector2(-175, -80),
			Vector2(-225, -95), Vector2(-255, -125), Vector2(-320, -145), Vector2(-375, -150),
			Vector2(-410, -132),
		]),
		# Grande île du centre
		PackedVector2Array([
			Vector2(-75, -102), Vector2(-30, -125), Vector2(40, -118), Vector2(95, -92),
			Vector2(118, -65), Vector2(80, -48), Vector2(35, -45), Vector2(5, -22),
			Vector2(-20, -42), Vector2(-85, -38), Vector2(-90, -55), Vector2(-45, -72),
		]),
		# Île du sud-ouest
		PackedVector2Array([
			Vector2(-255, -5), Vector2(-215, -22), Vector2(-170, -12), Vector2(-155, 10),
			Vector2(-195, 24), Vector2(-240, 18),
		]),
		# Île de l'est
		PackedVector2Array([
			Vector2(180, -85), Vector2(215, -96), Vector2(255, -85), Vector2(260, -62),
			Vector2(215, -52), Vector2(182, -60),
		]),
		# Repaire du centre
		PackedVector2Array([
			Vector2(60, 90), Vector2(85, 68), Vector2(122, 72), Vector2(135, 100),
			Vector2(112, 125), Vector2(75, 120),
		]),
		# Îlots de l'ouest
		PackedVector2Array([
			Vector2(-375, 0), Vector2(-350, -15), Vector2(-325, 0), Vector2(-335, 22),
			Vector2(-365, 24),
		]),
		PackedVector2Array([
			Vector2(-120, 130), Vector2(-90, 118), Vector2(-68, 138), Vector2(-82, 162),
			Vector2(-112, 158),
		]),
		# Bancs du nord
		PackedVector2Array([
			Vector2(-250, -320), Vector2(-225, -335), Vector2(-195, -300), Vector2(-190, -262),
			Vector2(-215, -258), Vector2(-240, -285),
		]),
		PackedVector2Array([
			Vector2(-110, -265), Vector2(-80, -275), Vector2(-45, -240), Vector2(-60, -215),
			Vector2(-95, -230),
		]),
		PackedVector2Array([
			Vector2(60, -230), Vector2(95, -240), Vector2(120, -215), Vector2(98, -190),
			Vector2(66, -200),
		]),
		# Arc des petites îles, face à l'Europe
		PackedVector2Array([
			Vector2(345, -125), Vector2(368, -135), Vector2(388, -118), Vector2(375, -95),
			Vector2(350, -100),
		]),
		PackedVector2Array([
			Vector2(385, -45), Vector2(408, -52), Vector2(425, -30), Vector2(412, -5),
			Vector2(388, -12),
		]),
		PackedVector2Array([
			Vector2(400, 45), Vector2(422, 38), Vector2(436, 62), Vector2(424, 88),
			Vector2(402, 80),
		]),
		PackedVector2Array([
			Vector2(380, 140), Vector2(402, 132), Vector2(415, 155), Vector2(400, 180),
			Vector2(380, 172),
		]),
		PackedVector2Array([
			Vector2(330, 235), Vector2(365, 225), Vector2(385, 250), Vector2(368, 278),
			Vector2(335, 270),
		]),
	]
	# Dans l'ordre : deux marchands, puis les pirates.
	map.start_ports = _on_coast(map, [Vector2(-90, -47), Vector2(-150, 285), Vector2(98, 70)])
	map.start_positions = [Vector2(-115, -48), Vector2(-150, 262), Vector2(98, 45)]
	map.port_sites = _on_coast(map, [
		Vector2(-350, -275),
		Vector2(-505, -85),
		Vector2(-430, 150),
		Vector2(-330, -192),
		Vector2(-200, -90),
		Vector2(-205, 24),
		Vector2(-350, 24),
		Vector2(-95, 162),
		Vector2(-195, -285),
		Vector2(-50, -230),
		Vector2(90, -192),
		Vector2(60, -118),
		Vector2(215, -52),
		Vector2(150, 302),
		Vector2(350, -112),
		Vector2(386, -28),
		Vector2(401, 62),
		Vector2(380, 156),
		Vector2(332, 252),
	])
	return map


static func _on_coast(map: SeaMap, points: Array[Vector2]) -> Array[Vector2]:
	var placed: Array[Vector2] = []
	for point: Vector2 in points:
		placed.append(map.closest_coast_point(point))
	return placed
