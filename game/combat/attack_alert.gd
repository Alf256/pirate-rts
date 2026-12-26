class_name AttackAlert
extends Node
## Prévient le joueur qu'on l'attaque à terre hors de l'écran, ou qu'on prend un de ses
## ports : une annonce, un cercle rouge sur la minimap, et Espace pour y aller.

const KEY: Key = KEY_SPACE
const TEXTS: Dictionary[int, String] = {
	LandCombatSystem.Kind.SOLDIERS: "Vos soldats sont attaqués",
	LandCombatSystem.Kind.SETTLERS: "Vos colons sont attaqués",
	LandCombatSystem.Kind.PORTERS: "Vos porteurs sont attaqués",
	LandCombatSystem.Kind.SHIP: "Des soldats tirent sur votre navire",
	LandCombatSystem.Kind.BUILDING: "Vos bâtiments sont attaqués",
	LandCombatSystem.Kind.PORT: "On prend votre port : chassez ces soldats",
}

var _camera: MatchCamera
var _score: ScorePanel
var _minimap: Minimap
var _place: Vector2 = Vector2.INF


func setup(camera: MatchCamera, score: ScorePanel, minimap: Minimap) -> void:
	_camera = camera
	_score = score
	_minimap = minimap


func show_event(event: MatchEvent) -> void:
	if event.type != LandCombatSystem.ALERT:
		return
	var place: Vector2 = event.data["position"]
	if _camera.visible_area().has_point(MatchCamera.screen_from_map() * place):
		if event.data["kind"] == LandCombatSystem.Kind.PORT:
			_score.show_notice(TEXTS[LandCombatSystem.Kind.PORT])
		return
	_place = place
	_minimap.show_alert(place)
	_score.show_notice("%s  ·  Espace : y aller" % TEXTS[event.data["kind"]])


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.physical_keycode != KEY or _place == Vector2.INF:
		return
	_camera.look_at_map(_place)
	_place = Vector2.INF
	get_viewport().set_input_as_handled()
