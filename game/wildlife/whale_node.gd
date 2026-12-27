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
## En surface, elle monte souffler puis s'enfonce un peu, sans fin : durée, ampleur, et
## inclinaison en degrés. Une durée entière de fois dans `DIVE_START` : la boucle ne se voit pas.
const ROLL_PERIOD: float = 4.0
const ROLL_HEIGHT: float = 0.22
const ROLL_TILT: float = 4.0
## Instant du cycle, hauteur du corps et inclinaison en degrés.
const DIVE: Array[Vector3] = [
	Vector3(8.0, AFLOAT, 2.0), Vector3(9.8, -0.9, -14.0), Vector3(11.4, -2.4, -36.0),
	Vector3(13.2, -6.6, -46.0), Vector3(15.4, -10.4, -20.0), Vector3(17.6, -11.0, 0.0),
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
	Vector2(0.0, 0.0), Vector2(8.0, 0.0), Vector2(9.9, 0.026), Vector2(11.9, -0.024),
	Vector2(13.4, -0.014), Vector2(15.0, 0.0), Vector2(19.0, 0.0), Vector2(20.4, -0.022),
	Vector2(21.8, 0.012), Vector2(24.0, 0.0),
]
## Dans un saut, elle tourne sur elle-même d'un tour, et retombe sur le flanc.
const SPIN_START: float = 19.4
const SPIN_END: float = 23.4
## Temps pour passer d'un mouvement à l'autre, et pour suivre un changement de cap ou de vitesse.
const EASE_TIME: float = 1.6
const FOLLOW_TIME: float = 0.3
## Plus loin que cela, elle a changé de place : elle ne glisse pas jusque-là.
const FAR_JUMP: float = 12.0
## Moments où elle souffle, et durée d'un souffle.
const BLOW_MOMENTS: Array[float] = [0.6, 4.6]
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


static var _dive := Splash.new(11.9, 2.4, 5.5, 2.0, -3.0)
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

## Hauteur, inclinaison et courbure à rattraper après un changement de mouvement, leur vitesse,
## et le temps passé depuis.
var _gap: Vector3 = Vector3.ZERO
var _gap_speed: Vector3 = Vector3.ZERO
var _eased: float = EASE_TIME
## Instant du souffle commencé avant de plonger : il finit de monter.
var _breath: float = DIVE_START
## Place et cap reçus, suivis en douceur. Vide avant la première image.
var _followed: Array[Vector3] = []
var _is_under: bool = false
var _has_left: bool = false
## Vues reçues : l'heure, puis la place et le cap.
var _times: PackedFloat32Array = []
var _places: Array[Vector3] = []


func _init() -> void:
	gather(
		WhaleLook.MODELS[breed], 1, 16.0,
		{&"rate": 1.25, &"swell": 0.42, &"phase": randf() * TAU, &"detail_layer": SKIN}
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
	place = _follow(place, delta)
	position = MapSpace.to_scene(Vector2(place.x, place.y))
	rotation.y = MapSpace.to_yaw(place.z)
	_live(delta)
	_time = cycle
	_show_animals()


## Un virage ou un arrêt se prend peu à peu.
func _follow(place: Vector3, delta: float) -> Vector3:
	if _followed.is_empty() or (
		Vector2(place.x, place.y).distance_to(Vector2(_followed[0].x, _followed[0].y)) > FAR_JUMP
	):
		_followed = [place]
	var share: float = 1.0 - exp(-delta / FOLLOW_TIME)
	var last: Vector3 = _followed[0]
	_followed[0] = Vector3(
		lerpf(last.x, place.x, share), lerpf(last.y, place.y, share),
		lerp_angle(last.z, place.z, share)
	)
	return _followed[0]


## En surface, le début du cycle recommence. Au fond, elle attend.
func _live(delta: float) -> void:
	var before: float = cycle
	_eased += delta
	_breath += delta
	cycle += delta
	if before < DIVE_START:
		if _is_under:
			_breath = cycle
			_change_to(maxf(cycle, DIVE_START))
		elif cycle >= DIVE_START:
			cycle -= DIVE_START
	elif before <= BOTTOM and cycle > BOTTOM:
		if _is_under:
			cycle = BOTTOM
		else:
			is_breaching = hunter_id == 0 and randi() % CLIMBS_PER_BREACH == 0
	elif cycle >= PERIOD:
		_change_to(cycle - PERIOD)


## Passe à un autre instant du cycle sans que le corps saute : l'écart de pose et de vitesse
## s'efface pendant `EASE_TIME`.
func _change_to(moment: float) -> void:
	const STEP: float = 0.02
	var now: Vector3 = _body(cycle)
	var speed: Vector3 = (now - _body(cycle - STEP)) / STEP
	var gap: Vector3 = now + _left_to_ease() - _body(moment)
	var before: Vector3 = _left_to_ease()
	_eased += STEP
	speed += (_left_to_ease() - before) / STEP
	_gap = gap
	_gap_speed = speed - (_body(moment + STEP) - _body(moment)) / STEP
	_eased = 0.0
	cycle = moment


func _left_to_ease() -> Vector3:
	if _eased >= EASE_TIME:
		return Vector3.ZERO
	return (_gap + _gap_speed * _eased) * (1.0 - smoothstep(0.0, EASE_TIME, _eased))


## Hauteur, inclinaison en degrés et courbure à cet instant du cycle.
func _body(at: float) -> Vector3:
	if at < DIVE_START:
		var turn: float = TAU * (at - BLOW_MOMENTS[0]) / ROLL_PERIOD
		return Vector3(
			AFLOAT - ROLL_HEIGHT / 2.0 + ROLL_HEIGHT * cos(turn), 2.0 - ROLL_TILT * sin(turn), 0.0
		)
	var keys: Array[Vector3] = DIVE + (BREACH if is_breaching else CLIMB)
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
	var bent: int = 1
	while bent < BENDS.size() - 1 and BENDS[bent].x < at:
		bent += 1
	return Vector3(body.y, body.z, lerpf(
		BENDS[bent - 1].y, BENDS[bent].y, smoothstep(BENDS[bent - 1].x, BENDS[bent].x, at)
	))


func pose(_index: int, at: float) -> Transform3D:
	var body: Vector3 = _body(at) + _left_to_ease()
	var tilt: float = deg_to_rad(body.y)
	var placed: Transform3D = facing(
		Vector3(0.0, body.x, 0.0), Vector3(cos(tilt), sin(tilt), 0.0)
	)
	if is_breaching and at > SPIN_START and at < SPIN_END:
		var spin: float = TAU * smoothstep(SPIN_START, SPIN_END, at)
		placed.basis = placed.basis * Basis(Vector3.RIGHT, spin)
	return placed


func bend(_index: int, at: float) -> float:
	return (_body(at) + _left_to_ease()).z


func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	for moment: float in BLOW_MOMENTS:
		var age: float = ((_breath if at >= DIVE_START else at) - moment) / BLOW_TIME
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
