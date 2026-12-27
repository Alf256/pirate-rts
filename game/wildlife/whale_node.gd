class_name WhaleNode
extends AnimalGroup
## Une baleine que le joueur voit. Elle nage en surface et souffle ; quand elle
## disparaît de la vue, elle plonge en montrant sa queue. Elle remonte ensuite, et
## jaillit parfois hors de l'eau. De loin, seul son souffle se montre. `WhaleLook` dit ce qui
## distingue les races.

const PERIOD: float = 24.0
## Dans le cycle, fin de la nage en surface, puis arrivée au fond.
const DIVE_START: float = 8.0
const BOTTOM: float = 17.6
## Une remontée sur trois est un saut, jamais pendant une chasse.
const CLIMBS_PER_BREACH: int = 3
## De loin, le souffle est dessiné plus grand.
const FAR_BLOW: float = 1.8
## Hauteur du corps en surface : seul le dos sort de l'eau.
const AFLOAT: float = -0.4
## Instant du cycle, hauteur du corps et inclinaison en degrés.
const SWIM: Array[Vector3] = [
	Vector3(0.0, AFLOAT, 4.0), Vector3(3.2, AFLOAT - 0.25, -2.0), Vector3(5.2, AFLOAT + 0.1, 5.0),
	Vector3(8.0, AFLOAT, 4.0), Vector3(9.6, -1.5, -26.0), Vector3(11.0, -2.0, -46.0),
	Vector3(12.8, -7.0, -52.0), Vector3(15.0, -11.0, -20.0), Vector3(17.6, -11.0, 0.0),
]
const CLIMB: Array[Vector3] = [
	Vector3(20.0, -7.0, 20.0), Vector3(22.2, -1.6, 14.0), Vector3(24.0, AFLOAT, 4.0),
]
const BREACH: Array[Vector3] = [
	Vector3(18.8, -8.0, 52.0), Vector3(19.7, -0.5, 60.0), Vector3(20.5, 4.2, 44.0),
	Vector3(21.2, 2.6, 14.0), Vector3(21.9, -1.8, -4.0), Vector3(22.8, -2.0, 2.0),
	Vector3(24.0, AFLOAT, 4.0),
]
## Instant du cycle et courbure du corps : le dos s'arrondit, puis la queue se dresse.
const BENDS: Array[Vector2] = [
	Vector2(0.0, 0.0), Vector2(8.0, 0.0), Vector2(9.5, 0.03), Vector2(11.2, -0.028),
	Vector2(12.8, -0.02), Vector2(15.0, 0.0), Vector2(19.0, 0.0), Vector2(20.4, -0.022),
	Vector2(21.8, 0.012), Vector2(24.0, 0.0),
]
## Moments où elle souffle, et durée d'un souffle.
const BLOW_MOMENTS: Array[float] = [0.8, 4.6]
const BLOW_TIME: float = 3.4


class Splash:
	extends RefCounted
	## Instant du cycle, durée, rayon, hauteur, et place le long du corps.
	var moment: float
	var lasting: float
	var radius: float
	var height: float
	var along: float

	func _init(
		when: float, how_long: float, width: float, top: float, forward: float
	) -> void:
		moment = when
		lasting = how_long
		radius = width
		height = top
		along = forward


static var _dive := Splash.new(11.2, 2.4, 5.5, 2.0, -3.0)
static var _breach: Array[Splash] = [
	Splash.new(19.6, 2.0, 6.0, 5.0, 2.0),
	Splash.new(21.4, 2.8, 11.0, 7.5, 0.0),
]

## Instant du cycle, de 0 à `PERIOD`. Elle arrive toujours par le fond.
var cycle: float = BOTTOM
var is_breaching: bool = false
var breed: int = WhaleBreed.HUMPBACK
## Navire dont les baleinières rament vers elle, ou 0.
var hunter_id: int = 0
## Expérimentée, elle porte des cicatrices et de vieux harpons.
var is_old: bool = false:
	set(value):
		is_old = value
		(material_override as ShaderMaterial).set_shader_parameter(&"is_old", value)

var _is_under: bool = false
var _has_left: bool = false
## Vues reçues : l'heure, puis la place et le cap.
var _times: PackedFloat32Array = []
var _places: Array[Vector3] = []


func _init() -> void:
	gather(
		WhaleLook.MODELS[breed], 1, 16.0,
		{&"rate": 1.6, &"tail": 0.08, &"detail_layer": SKIN}
	)
	(material_override as ShaderMaterial).set_shader_parameter(&"has_scars", true)
	splash(5)
	wear(breed)


func wear(new_breed: int) -> void:
	breed = new_breed
	dress(WhaleLook.MODELS[breed])
	(material_override as ShaderMaterial).set_shader_parameter(&"fin", WhaleLook.FINS[breed])
	scale = Vector3.ONE * ModelScale.WHALE * WhaleLook.SIZES[breed]


## `WhaleDisplay` la fait avancer, même hors de l'écran.
func _process(_delta: float) -> void:
	pass


func show_whale(whale: Whale, time: float) -> void:
	_is_under = whale.is_under
	_has_left = false
	hunter_id = whale.hunter_id
	multimesh.visible_instance_count = 0 if whale.is_far else 1
	_spray.show_over_fog(whale.is_far)
	_spray.scale = Vector3.ONE * (FAR_BLOW if whale.is_far else 1.0)
	_times.append(time)
	_places.append(Vector3(whale.position.x, whale.position.y, whale.heading))


## Elle a quitté la vue : elle plonge là où elle était.
func leave() -> void:
	_is_under = true
	_has_left = true


## Elle a été prise : elle ne plonge pas.
func vanish() -> void:
	leave()
	cycle = BOTTOM


func is_gone() -> bool:
	return _has_left and cycle == BOTTOM


func advance(delta: float, time: float) -> void:
	while _times.size() > 1 and _times[1] <= time:
		_times.remove_at(0)
		_places.remove_at(0)
	var place: Vector3 = _places[0]
	if _times.size() > 1 and time > _times[0]:
		var weight: float = inverse_lerp(_times[0], _times[1], time)
		var next: Vector3 = _places[1]
		place = Vector3(
			lerpf(place.x, next.x, weight), lerpf(place.y, next.y, weight),
			lerp_angle(place.z, next.z, weight)
		)
	position = MapSpace.to_scene(Vector2(place.x, place.y))
	rotation.y = MapSpace.to_yaw(place.z)
	_live(delta)
	_time = cycle
	_show_animals()


## En surface, le début du cycle recommence. Au fond, elle attend.
func _live(delta: float) -> void:
	var before: float = cycle
	cycle += delta
	if before < DIVE_START:
		if _is_under:
			cycle = maxf(cycle, DIVE_START)
		elif cycle >= DIVE_START:
			cycle -= DIVE_START
	elif before <= BOTTOM and cycle > BOTTOM:
		if _is_under:
			cycle = BOTTOM
		else:
			is_breaching = hunter_id == 0 and randi() % CLIMBS_PER_BREACH == 0
	elif cycle >= PERIOD:
		cycle -= PERIOD


func pose(_index: int, at: float) -> Transform3D:
	var keys: Array[Vector3] = SWIM + (BREACH if is_breaching else CLIMB)
	var next: int = 1
	while next < keys.size() - 1 and keys[next].x < at:
		next += 1
	var before: Vector3 = keys[maxi(next - 2, 0)]
	var after: Vector3 = keys[mini(next + 1, keys.size() - 1)]
	var from: Vector3 = keys[next - 1]
	var to: Vector3 = keys[next]
	var body: Vector3 = from.cubic_interpolate_in_time(
		to, before, after, (at - from.x) / (to.x - from.x),
		to.x - from.x, before.x - from.x, after.x - from.x
	)
	var tilt: float = deg_to_rad(body.z)
	return facing(Vector3(0.0, body.y, 0.0), Vector3(cos(tilt), sin(tilt), 0.0))


func bend(_index: int, at: float) -> float:
	var next: int = 1
	while next < BENDS.size() - 1 and BENDS[next].x < at:
		next += 1
	return lerpf(
		BENDS[next - 1].y, BENDS[next].y, smoothstep(BENDS[next - 1].x, BENDS[next].x, at)
	)


func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	for moment: float in BLOW_MOMENTS:
		var age: float = (at - moment) / BLOW_TIME
		if age >= 0.0 and age < 1.0:
			var blowhole: Vector3 = pose(0, moment) * Vector3(WhaleLook.BLOWHOLES[breed], 0.0, 0.0)
			var blow: Vector2 = WhaleLook.BLOWS[breed]
			found.append(SeaSpray.Burst.create(
				Vector2(blowhole.x, blowhole.z), age, blow.x, blow.y, WhaleLook.LEANS[breed]
			))
	var splashes: Array[Splash] = [_dive]
	if is_breaching:
		splashes.append_array(_breach)
	for sprayed: Splash in splashes:
		var since: float = at - sprayed.moment
		if since >= 0.0 and since < sprayed.lasting:
			var place: Vector3 = pose(0, sprayed.moment) * Vector3(sprayed.along, 0.0, 0.0)
			found.append(SeaSpray.Burst.create(
				Vector2(place.x, place.z), since / sprayed.lasting, sprayed.radius, sprayed.height
			))
	return found
