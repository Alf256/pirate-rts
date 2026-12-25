class_name ScorePanel
extends VBoxContainer
## Barre du haut : les neuf ressources sur une ligne, les navires et les ports du
## joueur, puis les scores de tous.
## Affiche dessous les annonces et les refus d'ordres.

const NOTICE_TIME: float = 6.0
const SCORE_SIZE: int = 13

var _score_labels: Dictionary[int, Label] = {}

@onready var _background: PanelContainer = $Background
@onready var _totals: GoodsCounts = %Totals
@onready var _scores: GridContainer = %Scores
@onready var _limits: Label = %Limits
@onready var _notice: Label = %Notice
@onready var _notice_timer: Timer = $NoticeTimer


func _ready() -> void:
	_notice_timer.timeout.connect(_notice.hide)


## Hauteur de la barre, sans les annonces.
func bar_height() -> float:
	return _background.get_combined_minimum_size().y


func show_view(view: PlayerView) -> void:
	for player: Player in view.players.values():
		if not _score_labels.has(player.id):
			_add_score(player.id, player.faction)
		var you: String = " (toi)" if player.id == view.player_id else ""
		_score_labels[player.id].text = "%s%s  %d / %d" % [
			FactionNames.PLURAL[player.faction], you, player.score, view.target_score
		]
	var own: Player = view.players[view.player_id]
	var totals: Dictionary[int, String] = {}
	for goods: int in Goods.ALL:
		totals[goods] = str(Cost.available(view.own_ports(), goods))
	_totals.show_counts(totals)
	_limits.text = "Navires %d/%d\nPorts %d/%d" % [
		view.fleet_size(), own.max_ships, view.own_ports().size(), own.max_ports
	]


func show_event(event: MatchEvent) -> void:
	match event.type:
		Match.TIER_REACHED:
			show_notice("Palier atteint : jusqu'à %d navires et %d ports" % [
				event.data["max_ships"], event.data["max_ports"]
			])
		RescueSystem.SENT:
			show_notice("Plus aucun navire : un navire de secours arrive d'Europe")
		FoundingSystem.REFUSED:
			show_notice(event.data["reason"] as String)


func show_notice(text: String) -> void:
	_notice.text = text
	_notice.show()
	_notice_timer.start(NOTICE_TIME)


func _add_score(player_id: int, faction: int) -> void:
	var swatch := ColorRect.new()
	swatch.color = FactionColors.HULL[faction]
	swatch.custom_minimum_size = Vector2(13, 13)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scores.add_child(swatch)
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", SCORE_SIZE)
	_scores.add_child(label)
	_score_labels[player_id] = label
	# Deux lignes de scores, quel que soit le nombre de joueurs.
	_scores.columns = ceili(_score_labels.size() / 2.0) * 2
