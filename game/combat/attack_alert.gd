class_name AttackAlert
extends Node
## Prévient le joueur qu'on l'attaque à terre hors de l'écran, ou qu'on prend ou vole un de ses
## ports : une annonce, un cercle rouge sur la minimap, et Espace pour y aller.

const KEY: Key = KEY_SPACE
const TEXTS: Dictionary[int, String] = {
	LandCombatSystem.Kind.SOLDIERS: "Vos soldats sont attaqués",
	LandCombatSystem.Kind.CART: "Votre charrette est attaquée",
	LandCombatSystem.Kind.SHIP: "Des soldats tirent sur votre navire",
	LandCombatSystem.Kind.MARMOSET: "On tire sur votre ouistiti",
	LandCombatSystem.Kind.BUILDING: "Vos bâtiments sont attaqués",
}

var _camera: MatchCamera
var _score: ScorePanel
var _minimap: Minimap
var _place: Vector2 = Vector2.INF
var _faction: int = Faction.FRENCH


func setup(camera: MatchCamera, score: ScorePanel, minimap: Minimap) -> void:
	_camera = camera
	_score = score
	_minimap = minimap


func show_view(view: PlayerView) -> void:
	_faction = view.faction_of(view.player_id)


func show_event(event: MatchEvent) -> void:
	if event.type != LandCombatSystem.ALERT:
		return
	var place: Vector2 = event.data["position"]
	var text: String = TEXTS.get(event.data["kind"], "")
	if event.data["kind"] == LandCombatSystem.Kind.CART and _faction == Faction.ISLANDER:
		text = "On attaque un de vos porteurs"
	if event.data["kind"] == LandCombatSystem.Kind.PORT:
		text = "On prend %s : chassez ces soldats" % event.data["port_name"]
	elif event.data["kind"] == LandCombatSystem.Kind.THEFT:
		text = "Un ouistiti vole %s à %s" % [
			GoodsNames.counted(event.data["goods"] as int, 1), event.data["port_name"]
		]
	if _camera.visible_area().has_point(_camera.screen_from_map() * place):
		if event.data["kind"] in [LandCombatSystem.Kind.PORT, LandCombatSystem.Kind.THEFT]:
			_score.show_notice(text)
		return
	_place = place
	_minimap.show_alert(place)
	_score.show_notice("%s  ·  Espace : y aller" % text)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key == null or not key.pressed or key.physical_keycode != KEY or _place == Vector2.INF:
		return
	_camera.look_at_map(_place)
	_place = Vector2.INF
	get_viewport().set_input_as_handled()
