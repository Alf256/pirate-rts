class_name ShipNode
extends Node3D
## Navire aux couleurs de sa civilisation. Il se place entre les deux vues qui entourent l'heure
## affichée, car l'hôte envoie moins de vues que l'écran n'affiche d'images.


class Sample:
	extends RefCounted
	var time: float
	var position: Vector2
	var heading: float
	## Part de la mise à l'eau, 1 pour un navire à flot.
	var launch: float = 1.0


## De l'eau au bout des mâts, dans le jeu.
const MODEL_HEIGHT: float = 9.0
## Bercé par la houle : roulis, tangage et montée, en radians et en unités de carte.
const ROLL: float = 0.055
const PITCH: float = 0.035
const HEAVE: float = 0.08
const BEAT: float = 1.5
## Il pique du nez en glissant de sa cale, puis tangue de moins en moins.
const LAUNCH_DIVE: float = 0.16
const LAUNCH_SWING: float = 0.15
const LAUNCH_SWINGS: float = 2.5
## Sens du fanion de l'explorateur au repos, par rapport à la proue.
const FLAG_REST: float = PI
## Dans une tempête à pleine force : amplitude et vitesse du balancement, par rapport au calme.
const GALE_SWING: float = 4.2
const GALE_BEAT: float = 1.7
## Part de l'écart de vent rattrapée en une seconde.
const GALE_EASE: float = 1.2
## Vent à partir duquel l'équipage se bat contre la tempête, et vitesse sous laquelle il
## se croit à l'arrêt.
const CREW_GALE: float = 0.3
const CREW_STILL: float = 0.8
## Les marins restent aux canons ce temps après une bordée, en secondes.
const CREW_FIGHT: float = 14.0
## À l'ancre, ce qui reste du balancement, et vitesse où l'affichage suit l'hôte.
const ANCHOR_SWING: float = 0.12
const ANCHOR_EASE: float = 5.0

var _samples: Array[Sample] = []
## Place du fanion de l'explorateur sur un radeau, dans les unités du modèle.
const RAFT_FLAG: Vector3 = Vector3(-2.4, 0.5, -0.8)
## Places des caisses et du fanion sur chaque pirogue.
const CANOE_HOLDS: Dictionary[int, Vector3] = {
	ShipModels.Look.OUTRIGGER: Vector3(-0.9, 0.45, 0.0),
	ShipModels.Look.GREAT_PIROGUE: Vector3(0.35, 1.2, 1.2),
}
const CANOE_FLAGS: Dictionary[int, Vector3] = {
	ShipModels.Look.OUTRIGGER: Vector3(-4.6, 1.2, 0.0),
	ShipModels.Look.GREAT_PIROGUE: Vector3(-3.3, 1.2, 0.0),
}
## Un radeau est bas : son état s'écrit plus près de lui, en pixels du texte.
const RAFT_LABEL_DROP: float = -230.0

var _signs: Array[SignScale] = []
var _goods := GoodsIcon.new(16.0, 4.0)
var _model: Node3D
var _fittings: ShipFittings
var _guns: ShipGuns
var _anchor: ShipAnchor
var _cloth: MeshInstance3D
## Part de la descente de l'ancre : celle affichée, -1 tant qu'on l'ignore, et celle qu'elle rejoint en douceur.
var _anchor_share: float = -1.0
var _wanted_anchor: float = 0.0
var _is_anchor_falling: bool = false
var _furled: float = 0.0
var _crew: ShipCrew
var _captain: ShipCaptain
## Ceux d'une barque de pêche, qui n'a ni pont ni capitaine.
var _fishers: FishingCrew
## Ceux d'une pirogue, à la place des trois précédents.
var _canoe: CanoeCrew
var _pennant: FlagshipPennant
var _is_netting: bool = false
var _carcass: Carcass
var _launch: float = 1.0
var _launch_height: float = 0.0
var _shown_time: float = 0.0
## Avancée du balancement. Le départ au hasard évite que deux navires se balancent ensemble.
var _swing: float = randf() * TAU
## Force du vent de tempête, de 0 à 1, et celle que le navire rejoint en douceur.
var _gale: float = 0.0
var _wanted_gale: float = 0.0
var _speed: float = 0.0
## Temps que l'équipage passera encore aux canons.
var _fight_left: float = 0.0

@onready var _wake: Wake = $Wake
@onready var _wake_place: Transform3D = _wake.transform
@onready var _cargo: Node3D = $Cargo
@onready var _hold_label: Label3D = $HoldLabel
@onready var _explorer: Node3D = $Explorer
@onready var _name_label: Label3D = $NameLabel
@onready var _hull_bar: HullBar = $HullBar
@onready var _boarding_bar: MeshInstance3D = $BoardingBar
@onready var _level_label: Label3D = $LevelLabel
@onready var _repair_label: Label3D = $RepairLabel
@onready var _rescue_label: Label3D = $RescueLabel
@onready var _flagship_icon: Sprite3D = $FlagshipIcon
@onready var _explorer_place: Transform3D = _explorer.transform
@onready var _crates: Node3D = $Cargo/Crates
@onready var _crates_place: Transform3D = _crates.transform
@onready var _soldiers_label: Label3D = $SoldiersLabel


func _ready() -> void:
	_cargo.add_child(_goods)
	_fit_parts(ModelScale.SHIP)
	_signs.append(SignScale.follow(self, [
		_name_label, _hull_bar, _boarding_bar, _level_label, _repair_label, _rescue_label,
		_soldiers_label, _flagship_icon,
	], MODEL_HEIGHT))
	_signs.append(SignScale.follow(_cargo, [_goods], MODEL_HEIGHT))
	_signs.append(SignScale.follow(self, [_hold_label], MODEL_HEIGHT))


## Sillage, caisses, fanion et repères suivent la taille du navire.
func _fit_parts(size: float) -> void:
	_wake.transform = _wake_place.scaled(Vector3.ONE * size)
	_crates.transform = _crates_place.scaled(Vector3.ONE * size)
	_explorer.transform = _explorer_place.scaled(Vector3.ONE * size)
	for signs: SignScale in _signs:
		signs.above = MODEL_HEIGHT * size / ModelScale.SHIP


func set_look(type: int, faction: int, ship_class: int = ShipClass.NONE) -> void:
	if _model != null:
		_model.queue_free()
	_pennant = null
	var look: ShipModels.Look = ShipModels.look_of(type, faction, ship_class)
	var size: float = ShipModels.scale_of(look, ship_class)
	_fishers = null
	_canoe = null
	_model = ShipModels.create(look, faction)
	_model.scale = Vector3.ONE * size
	add_child(_model)
	LanternGlow.light(_model, size, LanternGlow.SHIP_WIDTH)
	NightLamp.sail(_model)
	ShipModels.light_fires(_model)
	_fit_parts(size)
	if ship_class == ShipClass.FISHING_BOAT or look in ShipModels.CANOES:
		_guns = null
		_anchor = null
		_cloth = null
		_crew = null
		_captain = null
		_fittings = ShipFittings.new()
		_model.add_child(_fittings)
		if look in ShipModels.CANOES:
			_canoe = CanoeCrew.board(_model)
			_crates.position = CANOE_HOLDS.get(look, Vector3.ZERO) * size
			_explorer.position = CANOE_FLAGS.get(look, Vector3.ZERO) * size
		else:
			_fishers = FishingCrew.board(_model, faction)
		return
	_crates.position = ShipModels.places(_model, "hold")[0] * size
	_explorer.position = ShipModels.places(_model, "explorer")[0] * size
	_fittings = ShipFittings.create(_model, faction)
	_model.add_child(_fittings)
	_guns = ShipGuns.create(_model)
	_model.add_child(_guns)
	_anchor = ShipAnchor.create(_model, maxf(_anchor_share, 0.0))
	_model.add_child(_anchor)
	_cloth = _model.find_child("cloth", true, false)
	_furled = 0.0
	_crew = ShipCrew.board(_model, faction, ShipModels.CREW[look])
	_captain = ShipCaptain.board(_model, faction)


## Le pêcheur hale tant que le filet est à l'eau.
func show_net(is_out: bool) -> void:
	if _fishers != null:
		_fishers.is_hauling = is_out
	if _canoe != null:
		_is_netting = is_out


func show_modules(modules: Array[int]) -> void:
	_fittings.show_modules(modules)


## Canons de chaque flanc, par sorte. Aucun sur un radeau.
func show_guns(broadside: Dictionary[int, int]) -> void:
	if _guns != null:
		_guns.show_guns(broadside)


## Bouches, dans la scène, des `count` canons qui tirent de ce côté.
func muzzles(direction: Vector2, count: int) -> PackedVector3Array:
	return PackedVector3Array() if _guns == null else _guns.muzzles(_is_larboard(direction), count)


func _is_larboard(direction: Vector2) -> bool:
	return Vector2.from_angle(_samples[-1].heading).cross(direction) < 0.0


## La baleine qu'il dépèce, le long de son bord. À la fin, ce qui reste coule.
func show_flensing(flensing: Flensing) -> void:
	if _carcass != null and _carcass.is_gone():
		_carcass.queue_free()
		_carcass = null
	if flensing == null:
		if _carcass != null:
			_carcass.sink()
		return
	if _carcass == null:
		_carcass = Carcass.moor(flensing.breed, flensing.is_larboard)
		add_child(_carcass)
	_carcass.show_left(flensing.left())


## Rien si aucune baleine n'est amarrée.
func carcass() -> Carcass:
	return _carcass


## `count` canons tirent de ce côté : l'équipage court les servir, le capitaine montre l'ennemi.
func show_broadside(direction: Vector2, count: int) -> void:
	if _crew == null:
		return
	_fight_left = CREW_FIGHT
	var facing: float = _samples[-1].heading
	_guns.fire(_is_larboard(direction), count)
	_crew.show_duty(ShipCrew.Duty.FIGHT, _is_larboard(direction))
	_captain.show_duty(ShipCrew.Duty.FIGHT)
	_captain.point(MapSpace.to_yaw(direction.angle() - facing))


## Rien sur un radeau.
func crew() -> ShipCrew:
	return _crew


## Personne sur un radeau.
func captain() -> ShipCaptain:
	return _captain


## À la place de `set_look`, tant que le navire amiral est un radeau.
func set_raft_look() -> void:
	if _model != null:
		_model.queue_free()
	_pennant = null
	_crew = null
	_canoe = null
	_captain = null
	_fit_parts(ModelScale.SHIP)
	_model = RaftModel.new()
	_model.scale = Vector3.ONE * ModelScale.SHIP
	add_child(_model)
	_fittings = ShipFittings.new()
	_model.add_child(_fittings)
	_guns = null
	_anchor = null
	_cloth = null
	_explorer.position = RAFT_FLAG * ModelScale.SHIP


## Une couronne près de la barre de coque, et une grande flamme au mât. La grande pirogue n'a que
## son panache et ses proues.
func show_flagship(ship: Ship, faction: int) -> void:
	_flagship_icon.visible = ship.is_flagship
	if _captain != null:
		_captain.wear(ship.is_flagship)
	if ship.is_flagship and not ship.is_raft and not ship.is_pirogue() and _pennant == null:
		_pennant = FlagshipPennant.create(faction, FlagshipPennant.MASTS[ship.type])
		_model.add_child(_pennant)
		if faction == Faction.PIRATE:
			Mascot.perch_on(_model, FlagshipPennant.MASTS[ship.type], ModelScale.SHIP, 0)


func show_name(ship_name: String) -> void:
	_name_label.text = ship_name


## Part de la coque qui reste, de 0 à 1.
func show_hull(ratio: float) -> void:
	_hull_bar.show_ratio(ratio)


## Le niveau 1, le plus courant, ne s'affiche pas pour ne pas charger l'écran. Une grosse
## classe, si : elle dit à l'adversaire ce qu'il affronte.
func show_level(level: int, ship_class: int = ShipClass.NONE) -> void:
	var parts: PackedStringArray = []
	if ShipClass.is_big(ship_class):
		parts.append(ShipClass.NAMES[ship_class])
	if level > 1:
		parts.append("Niv. %d" % level)
	_level_label.visible = not parts.is_empty()
	_level_label.text = "  ·  ".join(parts)


func show_boarding(progress: float) -> void:
	_boarding_bar.visible = progress > 0.0
	_boarding_bar.set_instance_shader_parameter(&"ratio", progress)


func show_repair(is_repairing: bool) -> void:
	_repair_label.visible = is_repairing


## Ce qui rend ce navire intouchable, son passé, ou qui le commande. Protégé : inutile de l'attaquer. Ensuite, le texte rappelle que sa capture ne
## rapporte rien.
func show_rescue(ship: Ship) -> void:
	var is_neutral: bool = Neutral.is_neutral(ship.owner_id)
	_rescue_label.visible = ship.is_rescue or ship.is_raft or ship.is_trader or is_neutral
	_rescue_label.text = "Secours protégé" if ship.is_protected else "Secours"
	_rescue_label.offset.y = RAFT_LABEL_DROP if ship.is_raft else 0.0
	if ship.is_trader:
		_rescue_label.text = (
			"Navire de la Compagnie" if ship.is_company
			else "Contrebandier" if ship.is_smuggler
			else "Flotte des Indes" if ship.is_treasure else "Navire marchand"
		)
	if is_neutral:
		_rescue_label.text = Neutral.NAMES[ship.owner_id]
	if ship.is_raft:
		_rescue_label.text = "Radeau"
		if ship.rebuild_progress > 0.0:
			_rescue_label.text += "  ·  %d %%" % floori(ship.rebuild_progress * 100.0)


## Soldats à bord, ou rien.
func show_soldiers(text: String) -> void:
	_soldiers_label.visible = not text.is_empty()
	_soldiers_label.text = text


func show_hold(hold: Array[int]) -> void:
	_cargo.visible = not hold.is_empty()
	_goods.show_goods(Goods.NONE if hold.is_empty() else hold[0])
	_hold_label.visible = hold.size() > 1
	_hold_label.text = "×%d" % hold.size()


func show_explorer(has_explorer: bool) -> void:
	_explorer.visible = has_explorer


## Part de la descente de son ancre, de 0 à 1.
func show_anchor(share: float) -> void:
	if _anchor_share < 0.0:
		# Vu pour la première fois : il était peut-être déjà à l'ancre.
		_anchor_share = share
	elif not is_equal_approx(share, _wanted_anchor):
		_is_anchor_falling = share > _wanted_anchor
	_wanted_anchor = share


func _show_anchor(elapsed: float) -> void:
	if _anchor_share < 0.0:
		return
	if _wanted_anchor <= 0.0 and _anchor_share < 0.005:
		_anchor_share = 0.0
	else:
		_anchor_share = lerpf(_anchor_share, _wanted_anchor, 1.0 - exp(-ANCHOR_EASE * elapsed))
	if _anchor == null:
		return
	if _anchor_share > 0.0 or _anchor.visible:
		_anchor.advance(
			_anchor_share, _is_anchor_falling, elapsed, _model.basis.inverse() * Vector3.DOWN
		)
	_furl()


func _furl() -> void:
	if is_equal_approx(_furled, _anchor_share):
		return
	_furled = _anchor_share
	_fittings.furl(_furled)
	if _cloth != null:
		SailFurl.prepare(_cloth)
		_cloth.set_instance_shader_parameter(&"furl", _furled)


## Force du vent à sa place, de 0 à 1. `cloth.gdshader` s'occupe des voiles et des drapeaux.
func show_gale(strength: float) -> void:
	_wanted_gale = strength


func add_sample(time: float, ship: Ship) -> void:
	var sample := Sample.new()
	sample.time = time
	sample.position = ship.position
	sample.heading = ship.heading
	if ship.launching != null:
		sample.launch = ship.launching.share
		_launch_height = ship.launching.height
	_samples.append(sample)


func show_at(time: float) -> void:
	while _samples.size() > 1 and _samples[1].time <= time:
		_samples.pop_front()
	var elapsed: float = maxf(time - _shown_time, 0.0)
	_shown_time = time
	_gale = lerpf(_gale, _wanted_gale, minf(GALE_EASE * elapsed, 1.0))
	_show_anchor(elapsed)
	_swing += elapsed * BEAT * lerpf(1.0, GALE_BEAT, _gale)
	var from: Sample = _samples[0]
	if _samples.size() == 1 or time <= from.time:
		_speed = 0.0
		_launch = from.launch
		_command(elapsed, 0.0)
		_show(from.position, from.heading)
		_wake.follow(0.0, 0.0, elapsed)
		return
	var to: Sample = _samples[1]
	var span: float = to.time - from.time
	_speed = from.position.distance_to(to.position) / span
	var turning: float = angle_difference(from.heading, to.heading) / span
	_command(elapsed, turning)
	var weight: float = inverse_lerp(from.time, to.time, time)
	_launch = lerpf(from.launch, to.launch, weight)
	_wake.follow(_speed if is_afloat() else 0.0, turning, elapsed)
	_show(from.position.lerp(to.position, weight), lerp_angle(from.heading, to.heading, weight))


## Donne à l'équipage le service du moment. `turning` : virage, en radians par seconde.
func _command(elapsed: float, turning: float) -> void:
	_fight_left -= elapsed
	if _canoe != null:
		_canoe.show_busy(_is_netting or (_speed >= CREW_STILL and not _canoe.is_fishing()))
	if _crew == null:
		return
	_captain.steer(turning)
	if _fight_left > 0.0:
		return
	var duty: ShipCrew.Duty = ShipCrew.Duty.SAILING
	if _gale > CREW_GALE:
		duty = ShipCrew.Duty.STORM
	elif _speed < CREW_STILL:
		duty = ShipCrew.Duty.RESTING
	_crew.show_duty(duty)
	_captain.show_duty(duty)


func _show(map_position: Vector2, heading: float) -> void:
	position = MapSpace.to_scene(map_position) + Vector3.UP * _launch_height * (
		1.0 - smoothstep(Launching.RELEASED, Launching.AFLOAT, _launch)
	)
	rotation.y = MapSpace.to_yaw(heading)
	_turn_explorer_flag(map_position, heading)
	_rock()


## Le fanion de l'explorateur suit le vent, comme les drapeaux du modèle.
func _turn_explorer_flag(place: Vector2, heading: float) -> void:
	var way: Vector2 = StormWind.way_at(place)
	if way != Vector2.ZERO:
		_explorer.rotation.y = MapSpace.to_yaw(way.angle() - heading - FLAG_REST)


func _rock() -> void:
	if _model == null:
		return
	var force: float = lerpf(1.0, GALE_SWING, _gale) * lerpf(1.0, ANCHOR_SWING, maxf(_anchor_share, 0.0))
	_model.rotation = Vector3(sin(_swing * 0.8) * ROLL, 0.0, sin(_swing) * PITCH) * force
	_model.position.y = sin(_swing + 0.9) * HEAVE * force
	if _launch < 1.0:
		# La houle ne le berce qu'une fois à flot.
		var calm: float = smoothstep(Launching.AFLOAT, 1.0, _launch)
		_model.rotation *= calm
		_model.position.y *= calm
		_model.rotation.z += _launch_pitch()


## Vrai dès que la coque porte sur l'eau.
func is_afloat() -> bool:
	return _launch >= Launching.AFLOAT


func _launch_pitch() -> float:
	if not is_afloat():
		var way: float = inverse_lerp(Launching.RELEASED, Launching.AFLOAT, _launch)
		return -LAUNCH_DIVE * sin(clampf(way, 0.0, 1.0) * PI)
	var after: float = inverse_lerp(Launching.AFLOAT, 1.0, _launch)
	return LAUNCH_SWING * sin(after * LAUNCH_SWINGS * TAU) * (1.0 - after)
