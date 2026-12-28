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
## Dessinée, elle sort un peu plus de l'eau : on lui voit l'œil.
const CARTOON_RISE: float = 0.45
## En surface, elle monte souffler puis s'enfonce un peu, sans fin : durée, ampleur, et
## inclinaison en degrés. Une durée entière de fois dans `DIVE_START` : la boucle ne se voit pas.
const ROLL_PERIOD: float = 4.0
const ROLL_HEIGHT: float = 0.22
const ROLL_TILT: float = 4.0
## Instant du cycle, hauteur du corps et inclinaison en degrés.
const DIVE: Array[Vector3] = [
	Vector3(8.0, AFLOAT, 2.0), Vector3(9.8, -0.7, -16.0), Vector3(11.4, -2.0, -40.0),
	Vector3(13.2, -6.6, -46.0), Vector3(15.4, -10.4, -20.0), Vector3(17.6, -11.0, 0.0),
]
## La baleine à bosse garde le dos haut, puis roule vers le fond.
const ROUND_DIVE: Array[Vector3] = [
	Vector3(8.0, AFLOAT, 2.0), Vector3(9.4, -0.1, -7.0), Vector3(10.6, -0.1, -26.0),
	Vector3(11.8, -1.5, -52.0), Vector3(13.4, -5.9, -60.0), Vector3(15.4, -10.4, -24.0),
	Vector3(17.6, -11.0, 0.0),
]
## Sa bosse se forme, tient, puis se déroule quand la queue se lève.
const HUMP_START: float = 8.6
const HUMP_FULL: float = 10.2
const HUMP_HELD: float = 10.8
const HUMP_END: float = 12.1
const CLIMB: Array[Vector3] = [
	Vector3(20.0, -7.0, 20.0), Vector3(22.2, -1.6, 14.0), Vector3(24.0, AFLOAT, 4.0),
]
const BREACH: Array[Vector3] = [
	Vector3(18.8, -8.0, 52.0), Vector3(19.7, -0.5, 60.0), Vector3(20.5, 4.2, 44.0),
	Vector3(21.2, 2.6, 14.0), Vector3(21.9, -1.8, -4.0), Vector3(22.8, -2.0, 2.0),
	Vector3(24.0, AFLOAT, 4.0),
]
## La colonne : points espacés de `LINK`, de l'arrière vers l'avant, et celui du milieu.
const LINKS: int = 8
const LINK: float = 2.0
const MIDDLE: int = 4
## La tête mène et la queue suit : retard, en secondes, par unité de longueur.
const LAG: float = 0.23
## Le corps ne se plie jamais plus que cela, en degrés, devant puis derrière.
const NECK: float = 22.0
const BACK: float = 42.0
const SUPPLE_TIME: float = 0.2
## De côté, il épouse la courbe de sa route, sans se plier plus que cela par unité.
const MOST_CURVE: float = 0.07
const CURVE_TIME: float = 0.7
## Vitesse, par seconde, où le sillage est entier.
const FULL_WAKE: float = 2.0
## Nage : battements par seconde, en radians, et angle de la queue en degrés.
const BEAT: float = 1.25
const BEAT_ANGLE: float = 14.0
## Dans un saut, elle tourne sur elle-même d'un tour, et retombe sur le flanc.
const SPIN_START: float = 19.4
const SPIN_END: float = 23.4
## Temps pour passer d'un mouvement à l'autre, et pour suivre un changement de cap ou de vitesse.
const EASE_TIME: float = 1.6
const FOLLOW_TIME: float = 0.3
## Plus loin que cela, elle a changé de place : elle ne glisse pas jusque-là.
const FAR_JUMP: float = 12.0
## Elle souffle surtout en perçant la surface, dès que l'évent est sorti de l'eau. Ensuite,
## un petit souffle à chaque tour de nage. De loin, où l'on ne voit que lui, il reste grand
## et vient deux fois plus souvent.
const FIRST_BLOW: float = 1.15
const SMALL_BLOW: float = 0.6
const BLOW_MOMENT: float = 4.6
const VENT_CLEAR: float = 0.12
## Après un saut, elle attend d'être retombée.
const BREACH_END: float = 22.6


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


## La tête perce l'eau, le dos glisse, puis la queue s'enfonce : de légers remous.
static var _dive: Array[Splash] = [
	Splash.new(9.4, 2.0, 2.4, 0.9, 4.0),
	Splash.new(10.6, 2.2, 3.2, 0.7, 1.0),
	Splash.new(12.0, 2.6, 4.4, 2.4, -4.0),
	Splash.new(12.9, 2.0, 2.8, 0.8, -5.5),
]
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

## Hauteur et inclinaison à rattraper après un changement de mouvement, leur vitesse, et le
## temps passé depuis.
var _gap: Vector2 = Vector2.ZERO
var _gap_speed: Vector2 = Vector2.ZERO
var _eased: float = EASE_TIME
var _blow := WhaleBlow.new()
## Force du souffle qui attend que l'évent sorte de l'eau, ou 0.
var _held_breath: float = 0.0
## Place et cap reçus, suivis en douceur. Vide avant la première image.
var _followed: Array[Vector3] = []
## Son élan et son virage, par seconde.
var _drift: Vector2 = Vector2.ZERO
var _turn: float = 0.0
## Angle de chaque point de la colonne par rapport au milieu, et phase de la nage.
var _angles: PackedFloat32Array = []
var _beat: float = randf() * TAU
var _curve: float = 0.0
var _wake := WhaleWake.new()
var _is_under: bool = false
var _is_far: bool = false
var _has_left: bool = false
## Vues reçues : l'heure, puis la place et le cap.
var _times: PackedFloat32Array = []
var _places: Array[Vector3] = []


func _init() -> void:
	gather(
		WhaleLook.model(breed), 1, 16.0,
		{&"rate": BEAT, &"detail_layer": SKIN}
	)
	(material_override as ShaderMaterial).set_shader_parameter(&"has_scars", true)
	(material_override as ShaderMaterial).set_shader_parameter(&"is_supple", true)
	_angles.resize(LINKS)
	splash(9)
	add_child(_wake)
	add_child(_blow)
	wear(breed)


func wear(new_breed: int) -> void:
	breed = new_breed
	dress(WhaleLook.model(breed))
	(material_override as ShaderMaterial).set_shader_parameter(&"fin", WhaleLook.FINS[breed])
	(material_override as ShaderMaterial).set_shader_parameter(
		&"fin_length", WhaleLook.FIN_LENGTHS[breed]
	)
	(material_override as ShaderMaterial).set_shader_parameter(&"build", WhaleLook.BUILDS[breed])
	scale = Vector3.ONE * ModelScale.WHALE * WhaleLook.SIZES[breed]


## `WhaleDisplay` la fait avancer, même hors de l'écran.
func _process(_delta: float) -> void:
	pass


func show_whale(whale: Whale, time: float) -> void:
	_is_under = whale.is_under
	_has_left = false
	hunter_id = whale.hunter_id
	multimesh.visible_instance_count = 0 if whale.is_far else 1
	_is_far = whale.is_far
	_blow.show_over_fog(whale.is_far)
	_spray.visible = not whale.is_far
	_times.append(time)
	_places.append(Vector3(whale.position.x, whale.position.y, whale.heading))


## Elle a quitté la vue : elle plonge sur son élan. Sa vraie place reste inconnue.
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
	_beat += delta * BEAT
	_curl(delta)
	_breathe(delta)
	_time = cycle
	_show_animals()


## Un virage ou un arrêt se prend peu à peu.
func _follow(place: Vector3, delta: float) -> Vector3:
	if _has_left and not _followed.is_empty():
		# Le virage commencé se redresse peu à peu.
		_turn *= exp(-delta / SUPPLE_TIME / 4.0)
		_drift = _drift.rotated(_turn * delta)
		_followed[0] += Vector3(_drift.x, _drift.y, _turn) * delta
		return _followed[0]
	if _followed.is_empty() or (
		Vector2(place.x, place.y).distance_to(Vector2(_followed[0].x, _followed[0].y)) > FAR_JUMP
	):
		_followed = [place]
		_drift = Vector2.ZERO
		_turn = 0.0
	var share: float = 1.0 - exp(-delta / FOLLOW_TIME)
	var last: Vector3 = _followed[0]
	_followed[0] = Vector3(
		lerpf(last.x, place.x, share), lerpf(last.y, place.y, share),
		lerp_angle(last.z, place.z, share)
	)
	if delta > 0.0:
		_drift = Vector2(_followed[0].x - last.x, _followed[0].y - last.y) / delta
		_turn = angle_difference(last.z, _followed[0].z) / delta
	return _followed[0]


## En surface, le début du cycle recommence. Au fond, elle attend.
func _live(delta: float) -> void:
	var before: float = cycle
	_eased += delta
	cycle += delta
	if before < DIVE_START:
		if before < BLOW_MOMENT and cycle >= BLOW_MOMENT:
			_held_breath = maxf(_held_breath, FIRST_BLOW if _is_far else SMALL_BLOW)
		elif _is_far and before < BLOW_MOMENT - ROLL_PERIOD and cycle >= BLOW_MOMENT - ROLL_PERIOD:
			_held_breath = FIRST_BLOW
		if _is_under:
			_change_to(maxf(cycle, DIVE_START))
		elif cycle >= DIVE_START:
			cycle -= DIVE_START
	elif before <= BOTTOM and cycle > BOTTOM:
		if _is_under:
			cycle = BOTTOM
		else:
			_held_breath = FIRST_BLOW
			is_breaching = hunter_id == 0 and randi() % CLIMBS_PER_BREACH == 0
	elif cycle >= PERIOD:
		_change_to(cycle - PERIOD)


## Passe à un autre instant du cycle sans que le corps saute : l'écart de pose et de vitesse
## s'efface pendant `EASE_TIME`.
func _change_to(moment: float) -> void:
	const STEP: float = 0.02
	var now: Vector2 = _body(cycle)
	var speed: Vector2 = (now - _body(cycle - STEP)) / STEP
	var gap: Vector2 = now + _left_to_ease() - _body(moment)
	var before: Vector2 = _left_to_ease()
	_eased += STEP
	speed += (_left_to_ease() - before) / STEP
	_gap = gap
	_gap_speed = speed - (_body(moment + STEP) - _body(moment)) / STEP
	_eased = 0.0
	cycle = moment


func _breathe(delta: float) -> void:
	if cycle >= DIVE_START and cycle <= BOTTOM:
		_held_breath = 0.0
	var place: Vector3 = vent()
	var is_open: bool = place.y > VENT_CLEAR * scale.y
	var is_leaping: bool = is_breaching and cycle > BOTTOM and cycle < BREACH_END
	if _held_breath > 0.0 and is_open and not is_leaping:
		var size: float = scale.x * _held_breath * (FAR_BLOW if _is_far else 1.0)
		_blow.breathe(WhaleLook.BLOWS[breed] * size, WhaleLook.LEANS[breed])
		_held_breath = 0.0
	_blow.advance(delta, place, rotation.y, place.y > 0.0)


## Place de l'évent en ce moment, le corps plié comme `animal.gdshader` le dessine.
func vent() -> Vector3:
	var on_body: Vector3 = WhaleLook.VENTS[breed] * WhaleLook.BUILDS[breed]
	var along: float = on_body.x / LINK + MIDDLE
	var link: int = clampi(int(along), 0, LINKS - 2)
	var points: PackedVector4Array = spine()
	var bone: Vector4 = points[link].lerp(points[link + 1], along - link)
	var middle := Vector2(bone.x, bone.y) + Vector2.from_angle(bone.z).orthogonal() * -on_body.y
	return transform * (pose(0, cycle) * Vector3(
		middle.x, middle.y, on_body.z + 0.5 * _curve * on_body.x * on_body.x
	))


func _left_to_ease(ahead: float = 0.0) -> Vector2:
	var since: float = maxf(_eased + ahead, 0.0)
	if since >= EASE_TIME:
		return Vector2.ZERO
	return (_gap + _gap_speed * since) * (1.0 - smoothstep(0.0, EASE_TIME, since))


## Hauteur et inclinaison en degrés à cet instant du cycle.
func _body(at: float) -> Vector2:
	if at < DIVE_START:
		var turn: float = TAU * (at - BLOW_MOMENT) / ROLL_PERIOD
		return Vector2(
			AFLOAT - ROLL_HEIGHT / 2.0 + ROLL_HEIGHT * cos(turn), 2.0 - ROLL_TILT * sin(turn)
		)
	var keys: Array[Vector3] = (ROUND_DIVE if WhaleLook.ARCHES[breed] > 1.0 else DIVE) + (BREACH if is_breaching else CLIMB)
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
	return Vector2(body.y, body.z)


func pose(_index: int, at: float) -> Transform3D:
	return _placed(at, _body(at) + _left_to_ease())


func _placed(at: float, body: Vector2) -> Transform3D:
	var tilt: float = deg_to_rad(body.y)
	var placed: Transform3D = facing(
		Vector3(0.0, body.x + (CARTOON_RISE if ArtStyle.is_cartoon else 0.0), 0.0), Vector3(cos(tilt), sin(tilt), 0.0)
	)
	if is_breaching and at > SPIN_START and at < SPIN_END:
		var spin: float = TAU * smoothstep(SPIN_START, SPIN_END, at)
		placed.basis = placed.basis * Basis(Vector3.RIGHT, spin)
	return placed


## Plie la colonne : chaque point prend l'inclinaison que le milieu a eue ou va avoir, et
## l'onde de la nage grandit jusqu'à la queue.
func _curl(delta: float) -> void:
	var tilt: float = _body(cycle).y + _left_to_ease().y
	var arch: float = WhaleLook.ARCHES[breed]
	var hump: float = WhaleLook.HUMPS[breed] * (
		smoothstep(HUMP_START, HUMP_FULL, cycle) - smoothstep(HUMP_HELD, HUMP_END, cycle)
	)
	for link: int in LINKS:
		var along: float = (link - MIDDLE) * LINK
		var ahead: float = along * LAG * arch
		var most: float = (NECK if along > 0.0 else BACK) * arch
		var bent: float = _tilt_ahead(ahead) + _left_to_ease(ahead).y - tilt
		var back: float = maxf(LINK * 2.0 - along, 0.0) / 11.4
		var target: float = most * tanh(bent / most) + BEAT_ANGLE * back * back * sin(
			_beat - back * 2.4
		) - hump * along
		_angles[link] = lerpf(_angles[link], deg_to_rad(target), 1.0 - exp(-delta / SUPPLE_TIME))
	var speed: float = _drift.length()
	var curve: float = _turn * scale.x / maxf(speed, 1.0)
	_curve = lerpf(
		_curve, clampf(curve, -MOST_CURVE, MOST_CURVE), 1.0 - exp(-delta / CURVE_TIME)
	)
	var material: ShaderMaterial = material_override
	material.set_shader_parameter(&"spine", spine())
	material.set_shader_parameter(&"curve", _curve)
	material.set_shader_parameter(&"stroke", _beat)
	_wake.follow(
		_body(cycle).x + _left_to_ease().x, 0.0 if _is_far else speed / FULL_WAKE, _curve,
		Carcass.GIRTHS[breed] * WhaleLook.BUILDS[breed].z * 0.8, delta
	)


func _tilt_ahead(ahead: float) -> float:
	var at: float = cycle + ahead
	if cycle < DIVE_START or at < DIVE_START:
		return _body(fposmod(at, DIVE_START)).y
	return _body(at if at < PERIOD else at - PERIOD).y


## Place et angle de chaque point de la colonne, par rapport au milieu du corps.
func spine() -> PackedVector4Array:
	var points: PackedVector4Array = []
	points.resize(LINKS)
	points[MIDDLE] = Vector4(0.0, 0.0, _angles[MIDDLE], 0.0)
	for link: int in range(MIDDLE + 1, LINKS):
		points[link] = _next_link(points[link - 1], _angles[link], 1.0)
	for link: int in range(MIDDLE - 1, -1, -1):
		points[link] = _next_link(points[link + 1], _angles[link], -1.0)
	return points


static func _next_link(from: Vector4, angle: float, way: float) -> Vector4:
	var step: Vector2 = Vector2.from_angle((from.z + angle) / 2.0) * LINK * way
	return Vector4(from.x + step.x, from.y + step.y, angle, 0.0)


func bursts(at: float) -> Array[SeaSpray.Burst]:
	var found: Array[SeaSpray.Burst] = []
	var splashes: Array[Splash] = _dive.duplicate()
	if is_breaching:
		splashes.append_array(_breach)
	for sprayed: Splash in splashes:
		var since: float = at - sprayed.moment
		if since >= 0.0 and since < sprayed.lasting:
			var place: Vector3 = (
				_placed(sprayed.moment, _body(sprayed.moment)) * Vector3(sprayed.along, 0.0, 0.0)
			)
			# L'écume reste où elle est née ; la baleine avance.
			place.x -= _drift.length() / scale.x * since
			found.append(SeaSpray.Burst.create(
				Vector2(place.x, place.z), since / sprayed.lasting, sprayed.radius, sprayed.height
			))
	return found
