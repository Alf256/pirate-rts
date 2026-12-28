class_name ScorePanel
extends VBoxContainer
## Barre du haut, sur une seule ligne : les dix ressources, les navires et les ports du
## joueur, puis les scores de tous, le sien en doré, et le score à atteindre.
## Affiche dessous les annonces et les refus d'ordres.

const NOTICE_TIME: float = 6.0
const SCORE_SIZE: int = 12
const OWN_COLOR: Color = Color(1.0, 0.82, 0.4)

var _score_labels: Dictionary[int, Label] = {}
var _view: PlayerView
var _port_id: int = 0

@onready var _background: PanelContainer = $Background
@onready var _totals: GoodsCounts = %Totals
@onready var _colony: Label = %Colony
@onready var _scores: HBoxContainer = %Scores
@onready var _target: Label = %Target
@onready var _happiness: HappinessCount = %Happiness
@onready var _troop: TroopCount = %Troop
@onready var _limits: Label = %Limits
@onready var _notice: Label = %Notice
@onready var _notice_timer: Timer = $NoticeTimer


func _ready() -> void:
	_notice_timer.timeout.connect(_notice.hide)


## Hauteur de la barre, sans les annonces.
func bar_height() -> float:
	return _background.get_combined_minimum_size().y


func show_view(view: PlayerView) -> void:
	if _view != null:
		_announce_night(_view, view)
	_view = view
	for player: Player in view.players.values():
		if not _score_labels.has(player.id):
			_add_score(player.id, player.faction, player.id == view.player_id)
		_score_labels[player.id].text = "%s %d" % [FactionNames.PLURAL[player.faction], player.score]
	_target.text = "Objectif %d" % view.target_score
	var own: Player = view.players[view.player_id]
	_show_stock()
	_happiness.show_view(view)
	_troop.show_view(view)
	_limits.text = "Navires %d/%d   Ports %d/%d" % [
		view.fleet_size(), own.max_ships, view.own_ports().size(), own.max_ports
	]


## Montre le stock de cette colonie. 0 : on garde la dernière montrée.
func select_port(port_id: int) -> void:
	if port_id != 0:
		_port_id = port_id
		_show_stock()


## Une colonie ne paie qu'avec son stock : la barre n'en montre qu'une, le survol les compte
## toutes. Sans choix, ou une fois la colonie perdue, c'est la plus ancienne.
func _show_stock() -> void:
	if _view == null:
		return
	var ports: Array[Port] = _view.own_ports()
	var shown: Port = _view.ports.get(_port_id)
	if shown == null or shown.owner_id != _view.player_id:
		shown = null if ports.is_empty() else ports[0]
	_colony.visible = shown != null
	_colony.text = shown.port_name if shown != null else ""
	var own: int = _view.faction_of(_view.player_id)
	var stock: Dictionary[int, String] = {}
	var lines: PackedStringArray = ["Dans toutes vos colonies :"]
	for goods: int in Goods.ALL:
		var total: int = 0
		for port: Port in ports:
			total += port.stock_of(goods)
		# Les Indigènes volent presque tout : ce qu'ils n'ont pas laisse sa place au bonheur.
		if total > 0 or own != Faction.ISLANDER or Goods.can_obtain(own, goods):
			stock[goods] = str(shown.stock_of(goods) if shown != null else 0)
		lines.append("%s : %d" % [GoodsNames.NAMES[goods], total])
	_totals.show_counts(stock)
	_totals.tooltip_text = "\n".join(lines)
	_colony.tooltip_text = _totals.tooltip_text


func _announce_night(before: PlayerView, now: PlayerView) -> void:
	var was: float = DayCycle.night_share(before.balance(), before.time)
	var share: float = DayCycle.night_share(now.balance(), now.time)
	if was == 0.0 and share > 0.0:
		show_notice("La nuit tombe : tout le monde voit moins loin")
	elif was == 1.0 and share < 1.0:
		show_notice("L'aurore se lève : la vue revient")


func show_event(event: MatchEvent) -> void:
	match event.type:
		Match.TIER_REACHED:
			show_notice("Palier atteint : jusqu'à %d navires et %d ports" % [
				event.data["max_ships"], event.data["max_ports"]
			])
		RescueSystem.SENT:
			show_notice(
				"Plus de port : un explorateur arrive d'Europe pour en fonder un"
				if event.data["has_ships"]
				else "Plus aucun navire : un navire de secours arrive d'Europe"
			)
		FlagshipSystem.LOST:
			show_notice("Votre navire amiral est perdu : ramenez son radeau dans un de vos ports%s" % (
				", puis revenez à son épave" if event.data["has_wreck"] else ""
			))
		FlagshipSystem.REBUILT:
			show_notice(
				"Votre navire amiral est reconstruit : ses améliorations vous attendent à son épave"
				if _view.wrecks.has(_view.player_id) else "Votre navire amiral est reconstruit"
			)
		FishingSystem.CAUGHT:
			show_notice("Bonne pêche : +%d nourriture pour %s" % [
				event.data["food"], event.data["port_name"]
			])
		FishingSystem.MISSED:
			show_notice("Le filet remonte vide : attendez que les poissons reviennent en surface")
		FishingSystem.LAUNCHED:
			show_notice("Barque de pêche armée, %s : clic droit sur un banc de poissons pour l'y mener" % (
				event.data["port_name"]
			))
		WhalingSystem.CAUGHT:
			show_notice("%s pris%s : +%d points. Votre baleinier la dépèce pendant %d s" % [
				WhaleBreed.NAMES[event.data["breed"]],
				"" if event.data["breed"] == WhaleBreed.SPERM else "e",
				event.data["points"], roundi(event.data["time"] as float),
			])
		BoardingSystem.REPELLED:
			if event.data["owner_id"] == _view.player_id:
				show_notice(
					"Abordage manqué : une baleinière a chaviré. Il faudra du bois à bord pour la réparer"
				)
			elif event.data["target_owner_id"] == _view.player_id:
				show_notice("Abordage repoussé : une baleinière ennemie a chaviré")
		MagazineSystem.DRY:
			show_notice("%s n'a plus de %s : il ne peut plus tirer" % [
				event.data["ship_name"], "boulets" if event.data["has_powder"] else "poudre"
			])
		BoardingSystem.FAILED:
			if event.data["owner_id"] == _view.player_id:
				show_notice("Abordage repoussé (%d %% de chance) : votre équipage recommence dans %d s" % [
					roundi(event.data["chance"] * 100.0), roundi(_view.balance().boarding_retry_time)
				])
			elif event.data["target_owner_id"] == _view.player_id:
				show_notice("Votre équipage a repoussé un abordage : éloignez-vous avant le prochain")
		FlensingSystem.FINISHED:
			show_notice(_describe_flensing(event.data))
		WhalingSystem.ESCAPED:
			show_notice("La baleine s'est échappée : elle reparaîtra ailleurs, plus expérimentée%s" % (
				". Une baleinière a chaviré : il faudra du bois à bord pour la réparer"
				if event.data["has_lost_boat"] else ""
			))
		WhalingSystem.KILLED:
			show_notice("%s coulé%s au canon : il n'y a rien à récupérer" % [
				WhaleBreed.NAMES[event.data["breed"]],
				"" if event.data["breed"] == WhaleBreed.SPERM else "e",
			])
		WhaleRamSystem.RAMMED:
			if event.data["owner_id"] == _view.player_id:
				show_notice("%s expérimenté%s a heurté votre navire : -%d points de coque. Restez à distance" % [
					WhaleBreed.WITH_ARTICLES[event.data["breed"]],
					"" if event.data["breed"] == WhaleBreed.SPERM else "e",
					roundi(event.data["damage"] as float),
				])
		FoundingSystem.FOUNDED:
			show_notice("%s est fondé : +%d points" % [event.data["port_name"], event.data["points"]])
		VoyageSystem.EXPORTED:
			show_notice(describe_export(event.data))
		SinkingSystem.INSURED:
			show_notice("Assurance : %s à %s" % [
				_returned(event.data["count"] as int), event.data["port_name"],
			])
		TradingPostSystem.SHIPPED:
			show_notice("Commande de la métropole expédiée : +%d points" % event.data["points"])
		SmugglerSystem.CALLED:
			show_notice("Un contrebandier fait voile vers votre comptoir pirate")
		SmugglerSystem.SOLD:
			show_notice("Vendu au contrebandier : +%d points" % event.data["points"])
		TreasureFleetSystem.SENT:
			show_notice("La flotte des Indes prend la mer avec votre or")
		TreasureFleetSystem.SOLD:
			show_notice("L'or des Indes est arrivé : +%d points" % event.data["points"])
		TreasureFleetSystem.LOST:
			show_notice("Le galion de la flotte des Indes est perdu")
		RelicSystem.APPEARED:
			show_notice("Une relique est cachée sur une île : voyez la minicarte")
		RelicSystem.PICKED_UP:
			show_notice("Relique trouvée : portez-la à une de vos missions")
		RelicSystem.DROPPED:
			show_notice("Vos soldats sont tombés : la relique est restée sur place")
		RelicSystem.LOST:
			show_notice("La relique a coulé avec vos soldats")
		RelicSystem.DELIVERED:
			show_notice("Relique remise à la mission : +%d or" % event.data["gold"])
		FeastSystem.ENDED:
			if event.data["owner_id"] == _view.player_id:
				show_notice("Belle fête à %s : +%d points" % [
					event.data["port_name"], event.data["points"]
				])
		TroopSystem.NEEDED:
			show_notice("%s à %s : attribuez des ouistitis, ou rien ne s'y fera" % [
				_workplace_title(event.data), event.data["port_name"]
			])
		TroopSystem.TRAINED:
			show_notice("%s : un ouistiti de plus dans la troupe" % event.data["port_name"])
		MarmosetSystem.FETCHED:
			show_notice("Votre ouistiti rapporte %s : ramenez le dresseur au village" % (
				GoodsNames.counted(event.data["goods"] as int, 1)
			))
		MarmosetSystem.EMPTY_HANDED:
			show_notice("Rien à voler dans ce port : votre ouistiti revient les mains vides")
		MarmosetSystem.LOST:
			show_notice("Un ouistiti n'a pas retrouvé son dresseur : il est perdu")
		MarmosetSystem.DELIVERED:
			show_notice("Butin rapporté à %s : +%d points" % [
				event.data["port_name"], event.data["points"]
			])
		DesertersSystem.JOINED:
			show_notice("Des déserteurs vous rejoignent : %s" % Soldiers.describe(
				event.data["count"] as int, event.data["faction"] as int,
				event.data["weapon"] as int
			))
		CompanySystem.CALLED:
			show_notice("%s déborde : un navire de commerce vient charger" % (
				event.data["port_name"]
			))
		CompanySystem.SOLD:
			show_notice("Vendu au navire de commerce : +%d points" % event.data["points"])
		ExchangeSystem.SOLD:
			show_notice("Huile vendue en contrebande : +%d points" % event.data["points"])
		WreckSystem.RECOVERED:
			show_notice("Votre navire amiral a retrouvé ses améliorations")
		DerelictSystem.EXPLORED:
			show_notice(describe_finds(event.data))
		FoundingSystem.REFUSED, PortCaptureSystem.REFUSED:
			show_notice(event.data["reason"] as String)
		PortCaptureSystem.CAPTURED:
			show_notice(_describe_capture(event.data))
		ExploitationSystem.OUT_OF_TREES:
			show_notice("Votre scierie n'a plus assez d'arbres : ils repoussent en %d minutes" % roundi(
				_view.balance().tree_regrowth_time / 60.0
			))
		TradingPostSystem.OFFERED:
			show_notice("Commande de la métropole à %s : %s contre %s" % [
				event.data["port_name"],
				GoodsNames.counted(event.data["goods"] as int, event.data["count"] as int),
				GoodsNames.counted(Goods.GOLD, event.data["gold"] as int),
			])
		TradingPostSystem.DELIVERED:
			show_notice("Le navire marchand a laissé %s à %s" % [
				GoodsNames.counted(Goods.GOLD, event.data["gold"] as int),
				event.data["port_name"],
			])
		QuestSystem.OFFERED:
			show_notice("Un voyageur débarque à %s : %s" % [
				event.data["port_name"], _quest_kind(event).title
			])
		QuestSystem.MOVED:
			show_notice("%s : la quête passe à %s" % [
				_quest_kind(event).title, event.data["port_name"]
			])
		QuestSystem.WAITING:
			show_notice("%s : la quête attend votre prochaine colonie" % _quest_kind(event).title)
		QuestSystem.COMPLETED:
			var kind: QuestKind = _quest_kind(event)
			show_notice("%s : quête finie, %s" % [
				kind.title,
				QuestText.reward(kind, event.data["points"] as int)
			])
		QuestSystem.FAILED:
			show_notice("%s : quête perdue, une autre viendra" % _quest_kind(event).title)
		TradingPostSystem.LOST:
			show_notice("Navire marchand perdu avant %s : votre commande est remboursée" % (
				event.data["port_name"]
			))
		LightSystem.WENT_OUT:
			show_notice("Plus d'huile de baleine : le phare s'éteint")
		BuildingRepairSystem.DESTROYED:
			if event.data["owner_id"] == _view.player_id:
				show_notice("Bâtiment détruit : %s" % (
					Building.NAMES[event.data["building"]].to_lower()
				))


func _workplace_title(data: Dictionary) -> String:
	var building: int = data["building"]
	if building != Building.NONE:
		return Building.title(building, Faction.ISLANDER)
	return Deposit.title(data["goods"] as int, Faction.ISLANDER)


func _quest_kind(event: MatchEvent) -> QuestKind:
	return _view.balance().quest_kind(event.data["kind_id"] as StringName)


## « Trouvé dans l'épave : 1 or, 2 bois »
static func describe_finds(data: Dictionary) -> String:
	var loads: PackedStringArray = []
	for goods: int in data["loads"]:
		loads.append(GoodsNames.counted(goods, data["loads"][goods] as int))
	return "Trouvé dans l'épave : %s%s" % [
		", ".join(loads), ". Le reste ne tient pas dans la cale" if data["left"] > 0 else ""
	]


func _describe_capture(data: Dictionary) -> String:
	var from_id: int = data["from_id"]
	var to_id: int = data["to_id"]
	# Vide si le joueur ne voit pas ce port.
	var port_name: String = _view.ports[data["port_id"]].port_name
	var winner: String = FactionNames.PLURAL[_view.players[to_id].faction]
	if from_id == _view.player_id:
		return "Les %s vous ont pris %s" % [winner, port_name]
	var loser: String = FactionNames.PLURAL[_view.players[from_id].faction]
	if to_id == _view.player_id:
		return "Vous avez pris %s aux %s" % [port_name, loser]
	return "Les %s ont pris un port aux %s" % [winner, loser]


func show_notice(text: String) -> void:
	_notice.text = text
	_notice.show()
	_notice_timer.start(NOTICE_TIME)


func _add_score(player_id: int, faction: int, is_own: bool) -> void:
	var item := HBoxContainer.new()
	item.add_theme_constant_override(&"separation", 4)
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scores.add_child(item)
	var swatch := ColorRect.new()
	swatch.color = FactionColors.HULL[faction]
	swatch.custom_minimum_size = Vector2(10, 10)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.add_child(swatch)
	var label := Label.new()
	label.add_theme_font_size_override(&"font_size", SCORE_SIZE)
	if is_own:
		label.add_theme_color_override(&"font_color", OWN_COLOR)
	item.add_child(label)
	_score_labels[player_id] = label


func _describe_flensing(data: Dictionary) -> String:
	var taken: PackedStringArray = []
	for goods: int in [Goods.WHALE_OIL, Goods.FOOD]:
		var count: int = data["oil" if goods == Goods.WHALE_OIL else "food"]
		if count > 0:
			taken.append(GoodsNames.counted(goods, count))
	var lost: int = data["lost"]
	return "Baleine dépecée : %s à bord%s" % [
		"rien" if taken.is_empty() else ", ".join(taken),
		"" if lost == 0 else ", %d cargaison%s perdue%s" % [
			lost, "s" if lost > 1 else "", "s" if lost > 1 else ""
		],
	]


## Ce qu'a rapporté un voyage, et où en est le monopole de qui en a la compétence.
static func describe_export(data: Dictionary) -> String:
	var text: String = "Cargaison partie pour l'Europe : +%d points" % data["points"]
	if not data.has("streak"):
		return text
	var streak: int = data["streak"]
	var needed: int = data["streak_needed"]
	if streak >= needed:
		return text + ", monopole compris"
	return "%s (monopole : voyage %d sur %d)" % [text, streak, needed]


func _returned(count: int) -> String:
	return "%d cargaisons rendues" % count if count > 1 else "1 cargaison rendue"
