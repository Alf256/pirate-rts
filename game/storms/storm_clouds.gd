class_name StormClouds
extends MultiMeshInstance3D
## Nuages d'une tempête, enroulés en spirale autour de son centre. Les distances se
## comptent en part du rayon de la tempête.

const ARMS: int = 3
const PER_ARM: int = 20
## Le milieu reste dégagé.
const NEAREST: float = 0.4
const FARTHEST: float = 0.9
const LOWEST: float = 7.0
const HIGHEST: float = 13.0
const SMALLEST: float = 12.0
const LARGEST: float = 24.0
## Tours par seconde au bord ; le milieu tourne plus vite.
const TURN: float = 0.006
## Portée de la lueur d'un éclair.
const GLOW: float = 0.55
## Ce qui reste d'un nuage devant un navire, marge autour de la coque et part de
## l'opacité gagnée ou perdue en une seconde.
const VEIL_OVER_SHIP: float = 0.1
const SHIP_MARGIN: float = 7.0
const PARTING: float = 1.5


class Puff:
	extends RefCounted
	var angle: float
	var away: float
	var height: float
	var size: float
	var opacity: float
	var drawing: int
	var glow: float = 0.0
	## Part de l'opacité gardée, et celle qu'il doit atteindre.
	var veil: float = 1.0
	var wanted_veil: float = 1.0


var _puffs: Array[Puff] = []


func gather(seed_number: int) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = seed_number
	_puffs.clear()
	for index: int in ARMS * PER_ARM:
		var share: float = (floorf(float(index) / ARMS) + random.randf()) / PER_ARM
		var puff := Puff.new()
		puff.away = lerpf(NEAREST, FARTHEST, share)
		puff.angle = (
			TAU * (index % ARMS) / ARMS + share * 3.6 + random.randf_range(-0.28, 0.28)
		)
		puff.height = random.randf_range(LOWEST, HIGHEST)
		puff.size = lerpf(SMALLEST, LARGEST, share) * random.randf_range(0.75, 1.15)
		puff.opacity = lerpf(0.25, 0.95, smoothstep(0.45, 0.85, puff.away))
		puff.drawing = random.randi() % 8
		_puffs.append(puff)
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	var quad := QuadMesh.new()
	multimesh.mesh = quad
	multimesh.instance_count = _puffs.size()
	custom_aabb = AABB(Vector3(-1.5, -5.0, -1.5), Vector3(3.0, 45.0, 3.0))
	turn(0.0)


func turn(delta: float) -> void:
	# Du fond vers l'avant, pour que les plus proches recouvrent les autres.
	for puff: Puff in _puffs:
		puff.angle += TAU * TURN * delta / puff.away
		puff.veil = move_toward(puff.veil, puff.wanted_veil, PARTING * delta)
	_puffs.sort_custom(func(a: Puff, b: Puff) -> bool: return _nearness(a) < _nearness(b))
	for index: int in _puffs.size():
		var puff: Puff = _puffs[index]
		var place: Vector2 = Vector2.from_angle(puff.angle) * puff.away
		multimesh.set_instance_transform(
			index, Transform3D(Basis.IDENTITY, Vector3(place.x, puff.height, place.y))
		)
		multimesh.set_instance_custom_data(
			index, Color(puff.size, puff.opacity * puff.veil, puff.drawing, puff.glow)
		)


## Un éclair tombe à cet endroit.
func light(place: Vector2) -> void:
	for puff: Puff in _puffs:
		var distance: float = (Vector2.from_angle(puff.angle) * puff.away).distance_to(place)
		puff.glow = clampf(1.0 - distance / GLOW, 0.0, 1.0)


## Les nuages s'écartent devant ces navires, donnés en mètres depuis le centre de la
## tempête.
func part_over(ships: Array[Vector2], radius: float) -> void:
	var to_screen: Transform2D = MatchCamera.screen_from_map()
	for puff: Puff in _puffs:
		var place: Vector2 = Vector2.from_angle(puff.angle) * puff.away * radius
		# La caméra plonge vers -X et -Z : un nuage cache ce qui est derrière lui.
		var hidden: Vector2 = place - Vector2.ONE * puff.height
		puff.wanted_veil = 1.0
		for ship: Vector2 in ships:
			var gap: float = (to_screen * (hidden - ship)).length() - puff.size * 0.4
			puff.wanted_veil = minf(
				puff.wanted_veil, lerpf(VEIL_OVER_SHIP, 1.0, smoothstep(0.0, SHIP_MARGIN, gap))
			)


## La caméra regarde vers -X et -Z.
static func _nearness(puff: Puff) -> float:
	return (cos(puff.angle) + sin(puff.angle)) * puff.away
