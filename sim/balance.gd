class_name Balance
extends RefCounted
## Toutes les valeurs chiffrées du jeu. Les distances sont en unités de carte,
## les durées en secondes. Un navire mesure environ 4 unités.
##
## « Repère » signale une valeur de départ que la spécification ne fixe pas.


class Tier:
	extends RefCounted
	var score: int
	var max_ships: int
	var max_ports: int

	func _init(p_score: int, p_max_ships: int, p_max_ports: int) -> void:
		score = p_score
		max_ships = p_max_ships
		max_ports = p_max_ports


## Dernier niveau d'un port et de ses bâtiments.
const MAX_LEVEL: int = 5

## Du milieu du Fort à ses bastions. Un bâtiment ordinaire a `building_radius`.
const FORT_RADIUS: float = 4.8  # Repère
## Les arbres tombent jusque-là autour d'un Fort, pour qu'il voie et qu'on le voie.
const FORT_GLACIS: float = 12.0  # Repère

## Partie d'essai : attentes divisées et réserves pleines, pour tester vite.
const TRIAL_SPEED: float = 3.0
const TRIAL_FLEET: Array[int] = [
	ShipClass.SMALL, ShipClass.FRIGATE, ShipClass.GALLEON, ShipClass.SHIP_OF_THE_LINE,
	ShipClass.WHALER,
]
## De quoi bâtir et améliorer tous les bâtiments et toutes les extensions d'une colonie.
const TRIAL_RESERVE: int = 500
const TRIAL_MAX_STOCKPILE: int = 600
const TRIAL_CLEARING: float = 25.0

# Partie
var is_trial: bool = false
var target_score: int = 2000
var tiers: Array[Tier] = [
	Tier.new(0, 3, 2),
	Tier.new(200, 4, 3),
	Tier.new(400, 4, 4),
	Tier.new(600, 5, 5),
	Tier.new(800, 6, 6),
]

# Compétences
var starting_skill_points: int = 3
## Prix d'une compétence de chaque étage, et combien il en faut à l'étage précédent.
var skill_costs: Array[int] = [1, 1, 2]
var skill_stage_needs: Array[int] = [0, 1, 2]
## La même liste pour toutes les parties, dans l'ordre du livre de bord : nom, effet, étage,
## spécialités, ce qu'elle multiplie et ce qu'elle ajoute. `hull`, `speed` et
## `gun_reload` sont ceux de `ShipStats`.
static var skill_list: Dictionary[StringName, Skill] = Skill.by_id([
	Skill.create(
		&"forced_march", "Marche forcée", "Soldats %d %% plus rapides", 0,
		[Skill.Specialty.MILITARY, Skill.Specialty.PRIVATEERING],
		{&"soldiers_speed": 1.15}
	),
	Skill.create(
		&"steady_pay", "Solde", "Renforts %d %% plus rapides", 0,
		[
			Skill.Specialty.MILITARY,
			Skill.Specialty.FAITH,
			Skill.Specialty.FORTIFICATION,
		],
		{&"refill_speed": 1.4}
	),
	Skill.create(
		&"ramparts", "Remparts", "Bâtiments %d %% plus solides", 0,
		[Skill.Specialty.MILITARY, Skill.Specialty.FORTIFICATION],
		{&"solidity": 1.25}
	),
	Skill.create(
		&"fair_wind", "Bon vent", "Navires %d %% plus rapides", 0,
		[Skill.Specialty.PIRACY, Skill.Specialty.PRIVATEERING],
		{&"speed": 1.08}
	),
	Skill.create(
		&"carpenters", "Charpentiers", "1 bois répare %d points de plus", 0,
		[Skill.Specialty.PIRACY, Skill.Specialty.FORTIFICATION],
		{}, {&"repair_hull": 25}
	),
	Skill.create(
		&"dry_docks", "Cales sèches", "Navires construits %d %% plus vite", 0,
		[Skill.Specialty.TREASURE_FLEET],
		{&"ship_build_speed": 1.25}
	),
	Skill.create(
		&"good_harvests", "Bonnes récoltes", "Récolte %d %% plus rapide", 0,
		[Skill.Specialty.FAITH],
		{&"harvest_speed": 1.15}
	),
	Skill.create(
		&"full_stores", "Entrepôts pleins", "%d place de plus par ressource", 0,
		[Skill.Specialty.SMUGGLING, Skill.Specialty.TREASURE_FLEET],
		{}, {&"stockpile": 1}
	),
	Skill.create(
		&"good_roads", "Bonnes routes", "Charrettes %d %% plus rapides", 0,
		[Skill.Specialty.SMUGGLING],
		{&"cart_speed": 1.4}
	),
	Skill.create(
		&"volley_fire", "Tir groupé", "Tirs des soldats %d %% plus forts", 1,
		[Skill.Specialty.MILITARY, Skill.Specialty.FORTIFICATION],
		{&"soldiers_strength": 1.15}
	),
	Skill.create(
		&"veterans", "Vétérans", "Recrues %d niveau plus haut", 1,
		[Skill.Specialty.FAITH],
		{}, {&"recruit_level": 1}
	),
	Skill.create(
		&"siege", "Siège", "Ports pris %d %% plus vite", 1,
		[Skill.Specialty.MILITARY, Skill.Specialty.PRIVATEERING],
		{&"capture_speed": 1.4}
	),
	Skill.create(
		&"gunners", "Canonniers", "Canons rechargés %d %% plus vite", 1,
		[Skill.Specialty.PIRACY, Skill.Specialty.TREASURE_FLEET],
		{&"gun_reload": 1.0 / 1.15}
	),
	Skill.create(
		&"solid_oak", "Chêne massif", "%d %% de coque en plus", 1,
		[Skill.Specialty.TREASURE_FLEET],
		{&"hull": 1.15}
	),
	Skill.create(
		&"handling", "Manœuvre", "Navires : virage %d %% plus rapide", 1,
		[
			Skill.Specialty.SMUGGLING,
			Skill.Specialty.PIRACY,
			Skill.Specialty.PRIVATEERING,
		],
		{&"turn_rate": 1.2}
	),
	Skill.create(
		&"workshops", "Ateliers", "Recettes %d %% plus rapides", 1,
		[Skill.Specialty.SMUGGLING],
		{&"refining_speed": 1.25}
	),
	Skill.create(
		&"foremen", "Contremaîtres", "Chantiers %d %% plus rapides", 1,
		[Skill.Specialty.FAITH],
		{&"work_speed": 1.3}
	),
	Skill.create(
		&"grand_army", "Grande armée", "%d unité de soldats de plus", 2,
		[Skill.Specialty.MILITARY, Skill.Specialty.FORTIFICATION],
		{}, {&"max_soldiers": 1}
	),
	Skill.create(
		&"elite", "Élite", "Unités spéciales %d niveau plus tôt", 2,
		[Skill.Specialty.MILITARY, Skill.Specialty.PRIVATEERING],
		{}, {&"special_unit_level": -1}
	),
	Skill.create(
		&"admiralty", "Amirauté", "%d navire de plus", 2,
		[Skill.Specialty.PIRACY, Skill.Specialty.ROYAL_NAVY],
		{}, {&"max_ships": 1}
	),
	Skill.create(
		&"spyglass", "Longue-vue", "Navires voient %d %% plus loin", 2,
		[Skill.Specialty.SMUGGLING],
		{&"ship_vision": 1.3}
	),
	Skill.create(
		&"thriving_colony", "Colonie prospère", "%d charrette de chantier de plus par port", 2,
		[Skill.Specialty.FAITH],
		{}, {&"site_carts": 1}
	),
	Skill.create(
		&"good_deals", "Bonnes affaires", "%d points de plus par export", 2,
		[Skill.Specialty.TREASURE_FLEET],
		{}, {&"points": 10}
	),
	# Propres aux pirates. Les crochets d'abordage servent aussi aux corsaires.
	Skill.create(
		&"smugglers_post", "Comptoir pirate", "Débloque ce bâtiment", 0,
		[Skill.Specialty.SMUGGLING], {}, {&"smugglers_post": 1}
	),
	Skill.create(
		&"night_runs", "Passages de nuit", "Contrebandiers %d %% plus fréquents", 1,
		[Skill.Specialty.SMUGGLING], {&"smuggler_frequency": 1.5}
	),
	Skill.create(
		&"hidden_holds", "Doubles fonds", "Un contrebandier prend %d cargaisons de plus", 2,
		[Skill.Specialty.SMUGGLING], {}, {&"smuggler_load": 2}
	),
	Skill.create(
		&"point_blank", "À bout portant", "Tirs de près %d %% plus forts", 0,
		[Skill.Specialty.PIRACY], {&"point_blank_damage": 1.25}
	),
	Skill.create(
		&"plunder", "Part du butin", "%d points de plus par cargaison abordée", 2,
		[Skill.Specialty.PIRACY], {}, {&"stolen_cargo_points": 25}
	),
	Skill.create(
		&"deserters", "Déserteurs", "Des soldats d'élite vous rejoignent", 1,
		[Skill.Specialty.MILITARY], {}, {&"deserters": 1}
	),
	# Propres aux Français.
	Skill.create(
		&"battle_line", "Ligne de bataille", "3 navires proches tirent %d %% plus vite", 0,
		[Skill.Specialty.ROYAL_NAVY], {&"line_reload": 1.0 / 1.2}
	),
	Skill.create(
		&"ship_carpenters", "Charpentiers du bord", "Hors combat, vos navires se réparent seuls", 0,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"ship_carpenters": 1}
	),
	Skill.create(
		&"school", "École des mousses", "Débloque cette extension", 0,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"school": 1}
	),
	Skill.create(
		&"first_broadside", "Première bordée", "Double, après %d s sans tirer", 1,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"first_broadside": 30}
	),
	Skill.create(
		&"rigging_shot", "Tir au gréement", "Boulets chaînés : cible %d %% plus lente", 1,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"rigging_shot": 30}
	),
	Skill.create(
		&"royal_arsenal", "Arsenal royal", "Débloque ce bâtiment", 1,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"royal_arsenal": 1}
	),
	Skill.create(
		&"last_stand", "Jusqu'au dernier homme", "Un navire perdu tire encore %d secondes", 2,
		[Skill.Specialty.ROYAL_NAVY], {}, {&"last_stand": 10}
	),
	Skill.create(
		&"letter_of_marque", "Lettre de marque", "Vos navires peuvent aborder", 0,
		[Skill.Specialty.PRIVATEERING], {}, {&"letter_of_marque": 1}
	),
	Skill.create(
		&"boarding_hooks", "Crochets d'abordage", "%d points de chance de plus à l'abordage", 1,
		[Skill.Specialty.PRIVATEERING, Skill.Specialty.PIRACY], {}, {&"boarding_chance": 10}
	),
	Skill.create(
		&"prize_share", "Part de prise", "%d points de plus par abordage", 2,
		[Skill.Specialty.PRIVATEERING], {}, {&"boarding_points": 25}
	),
	Skill.create(
		&"fur_house", "Maison des fourrures", "Débloque ce bâtiment", 0,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"fur_house": 1}
	),
	Skill.create(
		&"convoys", "Convois", "2 navires chargés ensemble : %d %% plus vite", 0,
		[Skill.Specialty.EAST_INDIA_TREATY], {&"convoy_speed": 1.2}
	),
	Skill.create(
		&"insurance", "Assurance", "Une cargaison coulée vous est rendue", 0,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"insurance": 1}
	),
	Skill.create(
		&"indigo_works", "Indigoterie", "Débloque cette extension", 1,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"indigo_works": 1}
	),
	Skill.create(
		&"choice_of_orders", "Commandes au choix", "La métropole en propose %d à la fois", 1,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"commission_offers": 2}
	),
	Skill.create(
		&"company_ship", "Navire de commerce", "Il vend le trop-plein de vos ports", 1,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"company_ship": 1}
	),
	Skill.create(
		&"credit", "Crédit", "Chantiers : moitié d'avance, le reste après", 2,
		[Skill.Specialty.EAST_INDIA_TREATY], {}, {&"credit": 1}
	),
	Skill.create(
		&"monopoly", "Monopole", "3 fois le même export : %d %% de points en plus", 2,
		[Skill.Specialty.EAST_INDIA_TREATY], {&"monopoly_points": 1.3}
	),
	# Propres aux Espagnols.
	Skill.create(
		&"royal_fifth", "Quint du roi", "%d points de plus par or exporté", 0,
		[Skill.Specialty.TREASURE_FLEET], {}, {&"gold_points": 15}
	),
	Skill.create(
		&"treasure_fleet", "Flotte des Indes", "Un galion escorté exporte l'or en trop", 1,
		[Skill.Specialty.TREASURE_FLEET], {}, {&"treasure_fleet": 1}
	),
	Skill.create(
		&"royal_escort", "Escorte royale", "%d frégate de plus avec la flotte", 2,
		[Skill.Specialty.TREASURE_FLEET], {}, {&"treasure_escorts": 1}
	),
	Skill.create(
		&"relics", "Reliques", "À rapporter à une mission contre de l'or", 0,
		[Skill.Specialty.FAITH], {}, {&"relics": 1}
	),
	Skill.create(
		&"pilgrimage", "Pèlerinage", "%d or de plus par relique", 1,
		[Skill.Specialty.FAITH], {}, {&"relic_gold": 2}
	),
	Skill.create(
		&"reliquary", "Reliquaire", "%d points par relique", 2,
		[Skill.Specialty.FAITH], {}, {&"relic_points": 50}
	),
	Skill.create(
		&"casemates", "Casemates", "Soldats près d'un Fort : %d %% plus résistants", 1,
		[Skill.Specialty.FORTIFICATION], {&"fort_wounds": 1.0 / 1.4}
	),
	Skill.create(
		&"dry_powder", "Poudre sèche", "Canons des ports rechargés %d %% plus vite", 1,
		[Skill.Specialty.FORTIFICATION], {&"port_reload": 1.0 / 1.25}
	),
	Skill.create(
		&"grand_fort", "Grand fort", "%d canons de plus par Fort", 2,
		[Skill.Specialty.FORTIFICATION], {}, {&"fort_cannons": 2}
	),
])  # Repère
## Compétences acquises, par joueur. `Match` les y met toutes ; la vue d'un joueur, les
## siennes seulement.
var skills: Dictionary[int, Array] = {}
## Camp de chaque joueur, mis par `Match` et par sa vue.
var factions: Dictionary[int, int] = {}
# Quêtes
## Chaque tranche de `quest_slice` secondes de jeu apporte à chaque joueur une quête de la
## colonie et une quête maritime, à des moments tirés au sort : jamais avant
## `quest_earliest`, et à `quest_gap` au moins l'une de l'autre.
var quest_slice: float = 600.0
var quest_earliest: float = 180.0
var quest_gap: float = 60.0  # Repère
## Points de score d'une quête réussie, en plus de sa récompense.
var quest_points: int = 25
var quests: Array[QuestKind] = [
	QuestKind.create(
		&"tavern_feast", [Faction.PIRATE], "Fête à la taverne",
		"L'équipage a soif, capitaine, et la taverne est à sec. Remplissez les tonneaux :"
		+ " chacun paiera son écot.",
		QuestKind.Goal.PRODUCE, 4, 2, 1, {Goods.GOLD: 10}, Goods.RUM
	),
	QuestKind.create(
		&"governor_feast", [Faction.FRENCH], "Fête du gouverneur",
		"Le gouverneur donne une fête et veut une haie d'honneur. Présentez-lui vos"
		+ " mousquetaires en rang : il saura s'en souvenir.",
		QuestKind.Goal.MUSTER, 3, 1, 1, {Goods.GOLD: 10}
	),
	QuestKind.create(
		&"sardine_feast", [Faction.SPANISH], "Fête de la sardine",
		"Pour la fête de la sardine, tout le port attend une belle prise. Une sardine ?"
		+ " Non : une baleine !",
		QuestKind.Goal.WHALE, 1, 1, 1, {Goods.FOOD: 10}
	),
	QuestKind.create(
		&"convoy", [Faction.PIRATE], "Intercepter un convoi",
		"Un convoi anglais traverse nos eaux, les cales pleines d'or et une frégate sur le"
		+ " flanc. J'ai vu sa route : la voici, à l'encre.",
		QuestKind.Goal.INTERCEPT, 1, 0, 1, {}, Goods.NONE, QuestKind.Origin.SEA
	),
	QuestKind.create(
		&"galleon", [Faction.SPANISH], "Défendre un galion",
		"Un galion du roi fait voile vers ce port, et deux corsaires l'attendent en chemin."
		+ " Allez à sa rencontre, ou nous ne le reverrons pas.",
		QuestKind.Goal.ESCORT, 1, 0, 1, {}, Goods.NONE, QuestKind.Origin.SEA
	),
	QuestKind.create(
		&"furs", [Faction.FRENCH], "Expédier des fourrures",
		"À Paris, tout le monde veut son chapeau de castor. Envoyez des fourrures en Europe,"
		+ " d'où qu'elles viennent.",
		QuestKind.Goal.EXPORT, 5, 2, 1, {Goods.GOLD: 10}, Goods.FURS, QuestKind.Origin.SEA
	),
]  # Repère
## Navires d'un convoi, cargaisons de chaque navire marchand, et distance au-delà de
## laquelle l'escorte revient vers lui.
var convoy_merchants: int = 2
var convoy_escorts: int = 1
var convoy_goods: int = 2  # Repère
var escort_leash: float = 90.0  # Repère
## Corsaires qui guettent le galion, leur niveau, et leur écart à sa route au départ.
var corsairs: int = 2
var corsair_level: int = 3  # Repère
var corsair_spread: float = 60.0  # Repère

# Jour et nuit
var day_duration: float = 300.0  # Repère
var night_duration: float = 240.0
## Le crépuscule, et l'aurore.
var twilight_duration: float = 60.0
## Part de la portée de vue qui reste en pleine nuit.
var night_vision: float = 0.5  # Repère

# Points
var export_points: int = 50
var boarding_points: int = 50
var stolen_cargo_points: int = 50
## Pour une cargaison d'indigo abordée, en plus d'une autre.
var stolen_indigo_points: int = 50

# Bonheur des Indigènes
## Secondes pour un point, et ce qu'ajoute chaque exploitation au travail.
var happiness_time: float = 30.0
var happiness_exploitation_time: float = 10.0
var starting_happiness: int = 0
## Fête d'un village : son prix, sa durée et ses points de victoire.
var feast_cost: Dictionary[int, int] = {Goods.HAPPINESS: 10, Goods.FOOD: 1}  # Repère
var feast_time: float = 30.0  # Repère
var feast_points: int = 50  # Repère

# Ports
## Une cargaison d'une exploitation : le travail, l'aller et le retour de la charrette.
var harvest_time: float = 240.0
## Une cargaison d'indigo, au premier niveau de l'indigoterie. Elle gagne à chaque niveau autant
## qu'une exploitation.
var indigo_time: float = 360.0  # Repère
## Temps de travail le plus court, si la route est très longue.
var shortest_loading_time: float = 10.0  # Repère
## Cargaisons prêtes qu'une exploitation garde pour sa charrette.
var reserve_limits: Array[int] = [1, 2, 3, 4, 5]
var max_stockpile: int = 3
var stockpile_per_level: int = 1  # Repère : places gagnées à chaque niveau du port
var starting_stockpile: int = 1
## Bois du premier port : de quoi bâtir tout de suite sa première scierie.
var starting_wood: int = 2  # Repère
## Départ du premier port : cargaisons de chaque ressource que son camp peut se
## procurer sans voler, et distance où ses arbres sont abattus. Rien hors d'une partie d'essai.
var starting_reserve: int = 0
## Classes des navires donnés en plus du navire amiral. Chacun ajoute sa place à la flotte.
var starting_fleet: Array[int] = []
var starting_fleet_spacing: float = 18.0  # Repère
var starting_clearing: float = 0.0
## Un port ne construit que le petit navire de son camp.
var ship_build_time: float = 45.0  # Repère
## Un camp ne paie que les ressources qu'il peut se procurer sans voler : voir `Cost`.
var ship_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.FOOD: 1}  # Repère
## Arbres d'une cargaison de bois.
var trees_per_load: int = 4
## Un arbre abattu repousse en trois stades égaux, jamais aussi près de ce qui est bâti.
var tree_regrowth_time: float = 480.0
## Part de vitesse gagnée par la repousse autour d'une pépinière, selon son niveau.
var nursery_speed: Array[float] = [0.2, 0.4, 0.6, 0.8, 1.0]  # Repère
var regrowth_clearance: float = 12.0
## Une unité posée là retarde l'arbre : distance, et secondes avant de réessayer.
var regrowth_unit_clearance: float = 2.5  # Repère
var regrowth_retry_time: float = 10.0  # Repère
## Arbres qui grandissent au plus en une seconde, pour ne pas ralentir la partie.
var tree_regrowth_batch: int = 150  # Repère
## Animaux d'un gisement de gibier, et retour de chaque animal pris.
var herd_size: int = 6
var herd_return_time: float = 300.0
## Bancs de baleines sur la carte, taille d'un banc, et temps avant qu'un autre remplace
## celui qui a disparu.
var whale_pods: int = 5
## Vrai si un banc vit au départ près de chaque port.
var has_whales_near_ports: bool = false
var whale_pod_min: int = 2
var whale_pod_max: int = 4
var whale_return_time: float = 300.0
## Cargaisons d'une baleine de niveau 1, et prix d'une huile vendue par un port pirate.
var whale_oil: Dictionary[int, int] = {
	WhaleBreed.HUMPBACK: 2, WhaleBreed.BLUE: 1, WhaleBreed.SPERM: 4,
}
var whale_food: Dictionary[int, int] = {
	WhaleBreed.HUMPBACK: 2, WhaleBreed.BLUE: 4, WhaleBreed.SPERM: 1,
}
var smuggled_oil_points: int = 25
## Lâchers auxquels échapper pour atteindre les niveaux 2 à 5. Chacun ajoute `whale_level_goods`
## cargaisons de sa ressource principale.
var whale_level_escapes: Array[int] = [1, 3, 6, 10]
var whale_level_goods: int = 1
## Dégâts d'une vieille baleine, par niveau, à un navire qui passe à cette distance. Elle
## attend ensuite avant de recommencer.
var whale_ram_damage: Dictionary[int, float] = {4: 15.0, 5: 25.0}
var whale_ram_range: float = 8.0
var whale_ram_wait: float = 20.0
## Une baleine qui a fui reparaît après ce temps, au moins à cette distance.
var whale_away_time: float = 60.0  # Repère
var whale_away_distance: float = 300.0  # Repère
## Place d'une baleine autour du milieu de son banc.
var whale_slot_distance: float = 24.0  # Repère
## Un banc de cachalots va vers la tempête la plus proche, jusqu'à cette distance.
var pod_drift_speed: float = 1.2  # Repère
var pod_storm_distance: float = 30.0  # Repère
## Un banc naît loin des côtes, du bord de la carte et des autres.
var whale_coast_distance: float = 70.0  # Repère
var whale_edge_margin: float = 45.0  # Repère
var whale_spacing: float = 160.0  # Repère
## Son souffle se voit d'autant plus loin qu'elle.
var whale_blow_distance: float = 40.0  # Repère
## En paix, elle tourne autour d'un même endroit.
var whale_speed: float = 2.4  # Repère
var whale_turn_rate: float = 0.2  # Repère
var whale_roaming: float = 26.0  # Repère
## Temps en surface, puis sous l'eau, tirés au hasard à chaque fois.
var whale_surface_min: float = 25.0  # Repère
var whale_surface_max: float = 50.0  # Repère
var whale_dive_min: float = 8.0  # Repère
var whale_dive_max: float = 20.0  # Repère
## Le baleinier suit sa baleine et s'arrête à `whale_approach`. Il lâche ses baleinières
## jusqu'à `harpoon_range` ; elles rament `whaleboat_time`, puis lancent.
var harpoon_range: float = 36.0  # Repère
var whale_approach: float = 16.0  # Repère
var whaleboat_time: float = 5.0  # Repère
## Chance de harponner : elle suit le niveau du baleinier et celui de la baleine. Hors de
## la bonne distance, elle est multipliée par `harpoon_bad_distance`.
var harpoon_chance_base: float = 0.5
var harpoon_level_chance: float = 0.08
var harpoon_good_min: float = 14.0
var harpoon_good_max: float = 24.0
var harpoon_bad_distance: float = 1.0 / 3.0
## Une baleine prise, et ce que chaque niveau de la baleine y ajoute.
var whale_points: int = 50
var whale_level_points: int = 10
## Dépeçage : une baleine de niveau 1, puis chaque niveau de plus.
var flensing_time: float = 12.0
var flensing_level_time: float = 2.0
var whale_catch_experience: int = 3
var whale_miss_experience: int = 1
## Baleinières d'un baleinier. Un lancer manqué en chavire parfois une : elle est repêchée
## après un temps, puis réparée avec du bois pris à bord.
var whaleboats: int = 2
var whaleboat_capsize_chance: float = 0.25
var whaleboat_recovery_time: float = 30.0
var whaleboat_repair_wood: int = 1
## Travail et prix pour bâtir l'exploitation d'un gisement. Du bois seulement : tous
## les camps en ont à portée, donc personne n'est jamais bloqué.
var opening_time: float = 45.0  # Repère
var opening_cost: Dictionary[int, int] = {Goods.WOOD: 2}  # Repère
## Scierie : son prix, gardé pour la première, sa portée, combien par port, et la durée d'une
## cargaison, trajet de la charrette compris.
var sawmill_cost: Dictionary[int, int] = {Goods.WOOD: 2}  # Repère
var fishing_hut_cost: Dictionary[int, int] = {Goods.WOOD: 2}  # Repère
var sawmill_reach: float = 20.0  # Repère
var max_sawmills: int = 2  # Repère
var sawmill_time: float = 120.0  # Repère
## Travail des ouvriers pour un bâtiment.
var building_time: float = 90.0  # Repère
## Barque de pêche : niveau de la cabane qui l'arme, et prix pour en refaire une.
var fishing_boat_level: int = 3
var fishing_boat_cost: Dictionary[int, int] = {Goods.WOOD: 1}
## Bancs de poissons : leur nombre, leur distance à la côte et entre eux, le petit cercle où
## ils nagent, et le temps qu'ils passent en surface puis au fond.
var shoals: int = 26  # Repère
var shoal_nearest: float = 28.0  # Repère
var shoal_farthest: float = 55.0  # Repère
var shoal_spacing: float = 90.0  # Repère
var shoal_port_reach: float = 120.0  # Repère : chaque port en a un à cette distance au plus
var shoal_roaming: float = 9.0  # Repère
var shoal_speed: float = 1.2  # Repère
var shoal_surface_min: float = 30.0  # Repère
var shoal_surface_max: float = 55.0
var shoal_dive_min: float = 45.0  # Repère
var shoal_dive_max: float = 90.0
## Filet : portée, bonne distance, chance de prendre, part qui en reste hors de la bonne
## distance, temps dans l'eau, et nourriture prise.
var net_range: float = 24.0  # Repère
var net_good_min: float = 7.0  # Repère
var net_good_max: float = 15.0  # Repère
var net_approach: float = 11.0  # Repère
var net_chance: float = 0.8  # Repère
var net_bad_distance: float = 1.0 / 3.0
var net_time: float = 5.0  # Repère
var net_food: int = 1  # Repère
var warehouse_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.FURS: 1}  # Repère
var shipyard_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 1}  # Repère
var tower_cost: Dictionary[int, int] = {Goods.STONE: 2, Goods.GOLD: 2}  # Repère
var distillery_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.STONE: 1}  # Repère
var cloth_workshop_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 1}  # Repère
var powder_mill_cost: Dictionary[int, int] = {Goods.WOOD: 1, Goods.STONE: 3}  # Repère
var fur_house_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 2}  # Repère
var mission_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.STONE: 3}  # Repère
var royal_arsenal_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 3}  # Repère
var mint_cost: Dictionary[int, int] = {Goods.STONE: 3, Goods.GOLD: 2}  # Repère
var wreckers_light_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.STONE: 3}  # Repère
var lighthouse_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 4}  # Repère
## Huile qu'un port pirate garde pour son phare.
var light_oil_kept: int = 3
var trading_post_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 2}  # Repère
var tavern_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 2}
var smugglers_post_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 2}
var fort_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 3}  # Repère
## Place d'un bâtiment, choisie par le joueur : distance au port, rayon à dégager,
## hauteur du sol et écart de hauteur permis, distance à la mer d'un chantier naval ou d'un
## bâtiment du bord de l'eau, qui peut être plus loin du port.
var building_range: float = 85.0  # Repère : rayon de la zone, dont le milieu est à
var building_inland: float = 45.0  # Repère : cette distance du port, vers les terres
var coastal_reach: float = 80.0  # Repère
## Mise à l'eau, de la cale à la place devant le port.
var ship_launch_time: float = 8.0
var building_radius: float = 3.4  # Repère
var port_radius: float = 9.5  # Repère
var building_lowest_ground: float = 0.3  # Repère
var building_steepest_ground: float = 1.8  # Repère : les travaux l'aplanissent
var sawmill_yard_steepest_ground: float = 3.0  # Repère : les côtés du domaine d'une scierie
var shipyard_shore_range: float = 10.0  # Repère
var fishing_shore_range: float = 5.5  # Repère : la moitié du ponton est dans l'eau
var fishing_clearing: float = 5.0  # Repère : arbres abattus autour de la cour et du ponton
var fishing_lowest_ground: float = -0.6  # Repère : l'avant de la cour est sur pieux

# Niveaux d'un bâtiment. Chaque liste commence au niveau 1.
var warehouse_stockpile: Array[int] = [2, 4, 6, 8, 10]  # Repère : places de plus pour chaque ressource
var shipyard_build_time: Array[float] = [30.0, 22.0, 15.0, 12.0, 10.0]  # Repère : remplace `ship_build_time`
var tower_cannons: Array[int] = [1, 2, 3, 4, 5]  # Repère : canons de plus
var fort_cannons: Array[int] = [1, 2, 3, 4, 5]  # Repère : canons de plus, avec ceux de la tour
## Part de vitesse gagnée par une exploitation, selon le niveau de sa maison.
var exploitation_speed: Array[float] = [0.0, 0.15, 0.3, 0.45, 0.6]
## De même pour le champ, selon le niveau de son moulin, et la scierie, de sa scie à eau.
var mill_speed: Array[float] = [0.1, 0.2, 0.3, 0.4, 0.5]  # Repère
## Part de vitesse gagnée par les chantiers d'une colonie, selon le niveau de sa boulangerie.
var bakery_speed: Array[float] = [0.05, 0.1, 0.15, 0.2, 0.25]  # Repère
## Et ce qu'elle épargne sur le prix d'une unité de soldats, en centièmes.
var bakery_soldier_discount: Array[int] = [2, 4, 6, 8, 10]
## Points d'expérience d'un navire neuf, selon le niveau de l'école des mousses où il est lancé.
var school_experience: Array[int] = [1, 1, 2, 2, 3]
## Solidité gagnée par tous les bâtiments de la colonie, selon le niveau de sa charpenterie fine.
var carpentry_bonus: Array[float] = [0.05, 0.1, 0.15, 0.2, 0.25]  # Repère
## Part de sa vitesse qu'un camp de trappeurs garde la nuit, selon le niveau de ses coureurs des
## bois.
var runners_night_share: Array[float] = [0.2, 0.4, 0.6, 0.8, 1.0]
## Leur guérite, dès ce niveau : elle tire comme un seul mousquetaire. `watchtower_hit` : soldats
## abattus par tir.
var watchtower_level: int = 4
var watchtower_range: float = 22.0  # Repère
var watchtower_reload_time: float = 4.0  # Repère
var watchtower_hit: float = 0.2  # Repère
## Bâtiments uniques : points de plus pour une fourrure exportée, part de vitesse gagnée
## sur l'or, puis chance gagnée à l'abordage par un équipage reposé.
var fur_house_points: Array[int] = [20, 30, 40, 50, 60]  # Repère
var mission_gold_speed: Array[float] = [0.25, 0.4, 0.55, 0.7, 0.85]  # Repère
var tavern_boarding_chance: Array[float] = [0.04, 0.08, 0.12, 0.16, 0.2]  # Repère
## Ressources de moins pour chaque module, puis ressources manquantes que remplace 1 or.
var royal_arsenal_discount: Array[int] = [1, 2, 3, 4, 5]  # Repère après le niveau 1
var mint_gold_worth: Array[int] = [2, 3, 4, 5, 6]  # Repère après le niveau 1
## Les pirates, qui ne vendent pas leur or, s'en servent même sans hôtel des monnaies.
var pirate_gold_worth: int = 1
## Phare des naufrageurs : portée, et part de vitesse perdue par un navire ennemi éclairé.
var wreckers_light_range: Array[float] = [120.0, 160.0, 200.0, 240.0, 280.0]  # Repère après le niveau 1
var wreckers_light_slowdown: float = 0.2
## Portée de vue de tous les phares.
var lighthouse_vision: Array[float] = [400.0, 460.0, 520.0, 580.0, 640.0]  # Repère
## Comptoir commercial : or gagné en plus du nombre de cargaisons livrées.
var trading_post_profit: Array[int] = [1, 2, 3, 4, 5]  # Repère après le niveau 1
## Expérience d'une recrue à un Fort français, vitesse des renforts à un Fort espagnol, puis
## recrues gratuites que l'on
## peut garder.
var fort_recruit_experience: Array[int] = [2, 3, 4, 5, 6]  # Repère après le niveau 1
var fort_refill_speed: Array[float] = [2.0, 2.5, 3.0, 3.5, 4.0]  # Repère après le niveau 1
var tavern_free_recruits: Array[int] = [1, 2, 3, 4, 5]  # Repère après le niveau 1
## Commandes de la métropole : cargaisons demandées, attente avant la suivante, et temps
## que le navire marchand passe à quai.
var commission_smallest: int = 2
var commission_largest: int = 4
## Pour la plus petite commande, puis pour chaque cargaison de plus.
var commission_points: int = 50
var commission_extra_points: int = 10  # Repère
var commission_delay: float = 60.0
var trader_quay_time: float = 12.0  # Repère
## Navire de commerce : cargaisons qu'il emporte, points de plus que pour un
## export, et attente après son départ.
var company_load: int = 2  # Repère
var company_extra_points: int = 10  # Repère
var company_delay: float = 120.0  # Repère
## Contrebandier : cargaisons qu'il prend, or et points pour chacune, et temps entre deux.
var smuggler_load: int = 2
var smugglers_gold: Array[int] = [1, 2, 3, 4, 5]  # Repère : selon le niveau du comptoir pirate
var smuggled_points: int = 25
var smuggler_delay: float = 300.0
## Temps entre deux arrivées de déserteurs.
var deserters_delay: float = 360.0
## Flotte des Indes : cargaisons d'or du galion, frégates qui l'escortent, et temps entre deux
## flottes.
var treasure_fleet_load: int = 3  # Repère
var treasure_fleet_escorts: int = 1  # Repère
var treasure_fleet_delay: float = 120.0  # Repère
## Reliques : temps avant la première, puis avant la suivante ; or d'une relique ; distance où
## une unité la ramasse ou la remet ; écart avec la précédente et avec tout port.
var relic_first_delay: float = 60.0  # Repère
var relic_delay: float = 300.0
var relic_gold: int = 3
var relic_range: float = 3.0  # Repère
var relic_gap: float = 50.0  # Repère
## Autour d'un Fort, là où les casemates abritent les soldats.
var casemates_range: float = 20.0  # Repère
## Raffinage : ce qu'il faut pour une cargaison, et le temps de la fabriquer selon le
## niveau du bâtiment.
var refining_time: Array[float] = [60.0, 45.0, 30.0, 24.0, 20.0]  # Repère
var rum_recipe: Dictionary[int, int] = {Goods.FOOD: 2}
var cloth_recipe: Dictionary[int, int] = {Goods.FURS: 2}
var gunpowder_recipe: Dictionary[int, int] = {Goods.WOOD: 1, Goods.STONE: 1}
## Les pirates n'ont pas de fourrures sans voler : ils tissent le chanvre des champs.
var pirate_cloth_recipe: Dictionary[int, int] = {Goods.FOOD: 2}  # Repère
## Travail des ouvriers pour passer au niveau 2, puis à chaque suivant.
var upgrade_time: Array[float] = [60.0, 90.0, 120.0, 150.0]  # Repère
## Prix du niveau 2, puis 3, que chaque port paie avec ce qu'il a toujours à portée. Les
## niveaux 4 et 5 demandent aussi ce que fabriquent ses ateliers. Chaque prix tient dans le
## stock d'un port seul du même niveau.
var port_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 2, Goods.STONE: 2}, {Goods.WOOD: 3, Goods.STONE: 3, Goods.FOOD: 1},
	{Goods.WOOD: 4, Goods.STONE: 4, Goods.FOOD: 2, Goods.RUM: 1},
	{Goods.WOOD: 5, Goods.STONE: 5, Goods.FOOD: 3, Goods.CLOTH: 1},
]  # Repère
## Prix des niveaux 4 et 5, le même pour tous les bâtiments.
var late_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 5, Goods.STONE: 4, Goods.RUM: 1},
	{Goods.WOOD: 6, Goods.STONE: 5, Goods.RUM: 1, Goods.CLOTH: 1},
]  # Repère
## Ce que les Indigènes y paient à la place du rhum et de la toile.
var late_upgrade_happiness: Array[int] = [10, 20]  # Repère
var warehouse_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.STONE: 1}, {Goods.WOOD: 4, Goods.STONE: 2},
]  # Repère
var shipyard_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.STONE: 2}, {Goods.WOOD: 4, Goods.STONE: 3},
]  # Repère
var tower_upgrade_cost: Array[Dictionary] = [
	{Goods.STONE: 3, Goods.WOOD: 1}, {Goods.STONE: 4, Goods.WOOD: 2},
]  # Repère
## Une extension d'une exploitation : les bâtir, puis comme sa maison.
var extension_base_cost: Dictionary[int, int] = {Goods.WOOD: 2}  # Repère
var extension_base_time: float = 45.0  # Repère
## Jusqu'où le joueur peut les poser, du bord du domaine à celui de l'extension.
var extension_reach: float = 5.0  # Repère
## Maison d'une exploitation, scierie comprise.
var exploitation_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.FOOD: 1}, {Goods.WOOD: 4, Goods.FOOD: 2},
]  # Repère
var refinery_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.STONE: 2}, {Goods.WOOD: 4, Goods.STONE: 3},
]  # Repère
var barracks_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.STONE: 2}, {Goods.WOOD: 4, Goods.STONE: 3},
]  # Repère
var unique_upgrade_cost: Array[Dictionary] = [
	{Goods.WOOD: 3, Goods.STONE: 2}, {Goods.WOOD: 4, Goods.STONE: 3},
]  # Repère

## Attaque par des soldats : ce qu'un bâtiment supporte, au niveau 1 puis à chaque
## niveau, et ce que chaque soldat lui enlève par salve.
var building_base_solidity: float = 60.0  # Repère
var building_solidity_per_level: float = 30.0  # Repère
var soldiers_building_damage: float = 1.0  # Repère
## Un prix répare `building_repair_step` points de solidité.
var building_repair_cost: Dictionary[int, int] = {Goods.WOOD: 1}  # Repère
var building_repair_step: float = 30.0  # Repère
var building_repair_per_second: float = 2.0  # Repère
## Prise d'un port : temps à tenir, distance des soldats qui le prennent, et de ceux
## qui l'empêchent.
var port_capture_time: float = 30.0
var port_capture_range: float = 25.0  # Repère
var port_guard_range: float = 35.0  # Repère
## Soldats abattus par chaque boulet d'un port ou d'une tour.
var port_cannon_soldiers_hit: float = 0.3  # Repère

var port_founding_time: float = 10.0
var port_founding_range: float = 20.0  # Repère
var port_founding_points: int = 50
var port_loading_range: float = 20.0  # Repère
var harvest_range: float = 90.0  # Repère : gisements qu'un port peut exploiter
var port_vision: float = 170.0  # Repère
var port_repair_range: float = 55.0  # Repère
## Gratuite, près d'un port : 12 minutes pour une coque entière.
var port_repair_per_second: float = 0.2  # Repère
## Navire amiral : son radeau, puis sa reconstruction, payée ou non.
var raft_speed: float = 5.0  # Repère
var flagship_rebuild_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 1}  # Repère
var flagship_rebuild_time: float = 60.0  # Repère
var flagship_free_rebuild_time: float = 240.0  # Repère
## Pour reprendre ses modules à son épave : arrêt, et distance.
var wreck_search_time: float = 5.0
var wreck_search_range: float = 15.0
## Épaves à explorer. Une par joueur à chacune de ces distances de son port de départ : hors de
## vue au début.
var derelict_distances: Array[float] = [210.0, 290.0, 370.0]  # Repère
var derelict_spacing: float = 90.0  # Repère
var derelict_coast: float = 22.0  # Repère
var derelict_edge: float = 45.0  # Repère
var derelict_loads_min: int = 1
var derelict_loads_max: int = 3
var derelict_search_time: float = 10.0  # Repère
var derelict_search_range: float = 15.0  # Repère
## Sur ordre : un prix répare `repair_hull` points de coque. La toile s'y ajoutera
## quand un port saura en fabriquer (#138).
var repair_cost: Dictionary[int, int] = {Goods.WOOD: 1}  # Repère
var repair_hull: float = 50.0  # Repère
var paid_repair_per_second: float = 5.0  # Repère
var port_gun_level: int = 3  # Règle d'Alf : la petite tour à canon apparaît à ce niveau
var port_cannon_range: float = 60.0  # Repère
var port_cannon_arc: float = deg_to_rad(110.0)  # Repère : arc devant chaque canon
var port_cannon_damage: float = 5.0  # Repère
var port_cannon_damage_per_level: float = 2.5  # Repère
var port_cannon_reload_time: float = 5.0  # Repère

# Navires
## Arc que couvre chaque flanc. Le reste, devant la proue et derrière la poupe, est un angle mort.
var broadside_arc: float = deg_to_rad(110.0)  # Repère : comme les canons des ports
## Place que prend un navire, voiles et beaupré compris : la taille des modèles. Chaque
## classe la multiplie par `class_sizes`.
var ship_length: float = 9.4
var ship_beam: float = 3.0
var class_sizes: Dictionary[int, float] = {
	ShipClass.NONE: 1.0,
	ShipClass.SMALL: 0.64,
	ShipClass.FRIGATE: 0.95,
	ShipClass.GALLEON: 1.08,
	ShipClass.SHIP_OF_THE_LINE: 1.25,
	ShipClass.WHALER: 0.88,
	ShipClass.FISHING_BOAT: 0.32,
}
## Évitement : un navire prévoit sa route sur ce temps, regarde les navires à moins de cette
## distance, et garde cette marge entre deux coques.
var avoidance_time: float = 6.0  # Repère
var avoidance_late_time: float = 2.0  # Repère : pour celui qui a la priorité
var avoidance_distance: float = 70.0  # Repère
var avoidance_margin: float = 4.0  # Repère
var max_hull: float = 150.0  # Repère
## Ce qui distingue chaque type : voir `ShipStats`.
var ship_stats: Dictionary[int, ShipStats] = {
	ShipType.FRIGATE: ShipStats.create({
		&"turn_rate": 1.35,
	}),
	ShipType.GALLEON: ShipStats.create({
		&"hull": 1.2, &"speed": 0.8, &"turn_rate": 0.75, &"gun_reload": 1.15, &"holds": 2,
	}),
	ShipType.BRIG: ShipStats.create({
		&"hull": 0.8, &"speed": 1.15, &"turn_rate": 1.1,
		&"boarding_time": 0.35,
	}),
	ShipType.PIROGUE: ShipStats.create({
		&"hull": 0.9, &"speed": 1.2, &"turn_rate": 1.2, &"guns": 0,
	}),
}  # Repère
## Le petit navire des Indigènes n'a pas les valeurs des autres : 60 points de coque, vitesse 22.
var outrigger_stats: ShipStats = ShipStats.create({
	&"hull": 0.4, &"speed": 1.375, &"turn_rate": 1.4, &"guns": 0,
})  # Repère
## Les classes, sauf le navire amiral, qui garde les valeurs de son type. Le type donne à
## tous le temps d'abordage.
var class_stats: Dictionary[int, ShipStats] = {
	ShipClass.SMALL: ShipStats.create({
		&"hull": 0.6, &"speed": 1.25, &"turn_rate": 1.2, &"guns": 5,
	}),
	ShipClass.FRIGATE: ShipStats.create({
		&"speed": 1.15, &"turn_rate": 1.35, &"gun_reload": 0.8,
	}),
	ShipClass.GALLEON: ShipStats.create({
		&"hull": 1.35, &"speed": 0.8, &"turn_rate": 0.8, &"holds": 2,
	}),
	ShipClass.SHIP_OF_THE_LINE: ShipStats.create({
		&"hull": 1.6, &"speed": 0.65, &"turn_rate": 0.6, &"guns": 30, &"gun_reload": 1.6,
	}),
	ShipClass.WHALER: ShipStats.create({&"hull": 0.95, &"guns": 0, &"holds": 4}),
	ShipClass.FISHING_BOAT: ShipStats.create({
		&"hull": 0.2, &"speed": 0.95, &"turn_rate": 1.5, &"guns": 0, &"holds": 0,
	}),
}  # Repère
## Expérience et prix pour qu'un petit navire choisisse sa classe.
var class_experience: int = 3  # Repère
var class_cost: Dictionary[int, int] = _cost({Goods.WOOD: 3, Goods.STONE: 2, Goods.CLOTH: 1})  # Repère
## Modules : ce que chacun multiplie, avec les mêmes noms que `ShipStats`.
var module_effects: Dictionary[int, Dictionary] = {
	ShipModule.LARGE_HOLD: {&"speed": 0.9},
	ShipModule.REINFORCED_SAILS: {&"speed": 1.15},
	ShipModule.GRAPNELS: {},
	ShipModule.DOUBLED_HULL: {&"hull": 1.25},
	ShipModule.LARGE_RUDDER: {&"turn_rate": 1.4},
}  # Repère
## Cargaisons de bois, de pierre ou de nourriture dans une place de cale.
var bulk_per_hold: int = 4
## Places de plus avec une grande cale.
var large_hold: int = 1
var module_cost: Dictionary[int, Dictionary] = {
	ShipModule.LARGE_HOLD: _cost({Goods.WOOD: 3, Goods.STONE: 1}),
	ShipModule.REINFORCED_SAILS: _cost({Goods.WOOD: 1, Goods.CLOTH: 1}),
	ShipModule.GRAPNELS: _cost({Goods.WOOD: 2, Goods.STONE: 1}),
	ShipModule.DOUBLED_HULL: _cost({Goods.WOOD: 4, Goods.STONE: 2}),
	ShipModule.LARGE_RUDDER: _cost({Goods.WOOD: 2, Goods.CLOTH: 1}),
}  # Repère
var ship_speed: float = 16.0  # Repère : 1 400 à 1 700 unités jusqu'à l'Europe
var ship_turn_rate: float = 0.8  # Repère, en radians par seconde
var ship_arrival_radius: float = 3.0  # Repère
var ship_coast_clearance: float = 11.0  # Repère : distance gardée avec les côtes
var formation_spacing: float = 18.0  # Repère : écart entre navires d'un groupe
var loaded_speed_factor: float = 0.75
var ship_vision: float = 130.0  # Repère
## Trace d'un navire vide, puis d'un navire chargé : durée en secondes et largeur.
var wake_empty_duration: float = 20.0
var wake_loaded_duration: float = 60.0
var wake_empty_width: float = 4.0  # Repère
var wake_loaded_width: float = 8.0  # Repère
var wake_piece_length: float = 16.0  # Repère
var ship_name_max_length: int = 20
var port_name_max_length: int = 20

# Expérience des navires : un point par export, naufrage ou abordage réussi.
## Points à atteindre pour les niveaux 2 et 3.
var ship_level_experience: Array[int] = [2, 5]  # Repère
var ship_speed_per_level: float = 0.1  # Repère : part de vitesse gagnée à chaque niveau
## Niveaux 2 à 7 d'un baleinier. Au-delà du dernier niveau des autres navires, il ne gagne plus
## de vitesse : seules ses améliorations comptent.
var whaler_level_experience: Array[int] = [2, 5, 9, 14, 20, 27]
## Ce qu'ajoute chaque amélioration d'un baleinier : cargaisons, part de vitesse, et chance.
var upgrade_hold: int = 1
var upgrade_speed: float = 0.1
var upgrade_harpoon: float = 0.1
## Améliorations de combat : ce qui reste de la recharge, puis la chance de toucher ajoutée en
## deçà ou au-delà de `close_distance`, la bonne distance d'un canon court. Un pirate y tire
## aussi « à bout portant », avec la compétence.
var upgrade_gun_reload: float = 0.85
var upgrade_hit_chance: float = 0.1
var close_distance: float = 24.0
# Négociants
## Distance entre deux navires chargés qui voguent ensemble.
var convoy_distance: float = 40.0  # Repère
## Voyages de suite avec la même ressource, celui-ci compris, qui font un monopole.
var monopoly_voyages: int = 3  # Règle d'Alf
## Part du prix d'un chantier à payer d'avance quand on bâtit à crédit.
var credit_advance: float = 0.5  # Règle d'Alf
# Marine royale
## Navires armés d'un joueur, celui qui tire compris, et distance qui font une ligne de bataille.
var battle_line_ships: int = 3  # Règle d'Alf
var battle_line_distance: float = 40.0  # Repère
## Les charpentiers du bord : temps sans tirer ni être touché, coque rendue par seconde, et part
## de la coque qu'ils ne dépassent pas.
var ship_carpenters_wait: float = 20.0  # Repère
var ship_carpenters_speed: float = 1.0  # Repère
var ship_carpenters_share: float = 0.5  # Règle d'Alf
var first_broadside_power: float = 2.0  # Règle d'Alf
## Temps que dure un gréement abîmé, depuis le dernier boulet chaîné.
var rigging_time: float = 10.0  # Repère
## Ancre : distance d'une côte où elle tient, secondes pour la jeter puis pour la lever, et
## chance de toucher ajoutée quand elle est au fond.
var anchor_range: float = 60.0  # Repère
var anchor_drop_time: float = 3.0  # Repère
var anchor_weigh_time: float = 6.0  # Repère
var anchor_hit_chance: float = 0.1  # Repère

# Combat
## Bordée : chaque canon du flanc tire un boulet, qui touche ou tombe à l'eau.
var shot_damage: float = 3.0  # Repère : un boulet, au plus près
var gun_reload_time: float = 5.0  # Repère : pour chaque flanc
## Bonne distance, portée, puis dégâts de près et au bout de la portée.
var gun_stats: Dictionary[int, GunStats] = {
	GunType.SHORT: GunStats.create(0.0, 24.0, 36.0, 1.0, 0.6),
	GunType.LONG: GunStats.create(36.0, 64.0, 80.0, 0.8, 0.6),
}  # Repère
## Un pierrier vise l'équipage : ce qui reste de ses dégâts à la coque, puis le trouble que
## chaque boulet ajoute à l'équipage, au plus, et ce qu'il en perd par seconde.
var gun_damage: Dictionary[int, float] = {GunType.SWIVEL_GUN: 0.8}  # Repère
var gun_shock: Dictionary[int, float] = {GunType.SWIVEL_GUN: 0.08}  # Repère
var max_shaken: float = 0.5  # Repère
var crew_recovery: float = 0.08  # Repère
## Part de vitesse que chaque canon à bord fait perdre.
var gun_weight: float = 0.004  # Repère
## Canons : ceux d'un lot, son prix selon la portée, sa durée, et lots au plus en attente.
var gun_batch: int = 5  # Repère
var gun_cost: Dictionary[int, Dictionary] = {
	GunType.SHORT: _cost({Goods.WOOD: 1, Goods.STONE: 1}),
	GunType.LONG: _cost({Goods.WOOD: 1, Goods.STONE: 2}),
}  # Repère
var gun_batch_time: float = 15.0  # Repère
var forge_queue_limit: int = 6  # Repère
## Ce que chaque munition multiplie : dégâts de près, puis au bout de la portée.
var ammo_damage: Dictionary[int, Array] = {
	Ammo.ROUND_SHOT: [1.0, 1.0],
	Ammo.CHAIN_SHOT: [1.6, 0.4],
}  # Repère
## Soute à armement, en boulets et en tirs de poudre pour chaque canon que le navire peut porter.
var shots_per_gun: int = 20  # Repère
## Boulets d'un lot et son prix, tirs d'une poudre noire, et prix de la même charge pour un
## joueur qui n'a pas de poudre. Un clic déplace `shots_moved` boulets.
var ammo_batch: int = 100  # Repère
var ammo_cost: Dictionary[int, Dictionary] = {
	Ammo.ROUND_SHOT: _cost({Goods.STONE: 1}),
	Ammo.CHAIN_SHOT: _cost({Goods.WOOD: 1, Goods.STONE: 1}),
}  # Repère
var shots_per_powder: int = 100  # Repère
var bought_powder_cost: Dictionary[int, int] = _cost({Goods.WOOD: 2, Goods.STONE: 2})  # Repère
var shots_moved: int = 50
## Chance d'un boulet au niveau 1, à bonne distance, et ce qu'ajoute chaque niveau du navire.
## Hors de la bonne distance, elle est multipliée par `hit_bad_distance`.
var hit_chance_base: float = 0.5
var hit_level_chance: float = 0.08
var hit_bad_distance: float = 1.0 / 3.0
## Une baleine se touche mal au canon : sa part de la chance normale, et les dégâts qui la tuent.
var whale_hit_share: float = 1.0 / 3.0
var whale_hull: float = 30.0  # Repère
## Chance qu'une bordée chavire une baleinière partie à l'abordage de ce côté.
var boat_hit_chance: float = 0.15  # Repère
## Pendant une attaque, le navire se tient à cette part de la bonne distance de ses canons.
var attack_distance_share: float = 0.8  # Repère
## Avec des boulets chaînés, il s'approche davantage.
var chain_distance_share: float = 0.5  # Repère

# Abordage
var boarding_hull_ratio: float = 0.5
var boarding_time: float = 5.0
## Chance de prendre la cible au bout du contact, à niveau égal, puis ce qui s'y ajoute.
var boarding_chance_base: float = 0.5
var boarding_chance_per_level: float = 0.1
var boarding_chance_pirate: float = 0.15
var boarding_chance_whaler: float = -0.15
var boarding_chance_pirogue: float = -0.3  # Repère : 20 % à niveau égal
var grapnels_boarding_chance: float = 0.1  # Repère
var boarding_chance_min: float = 0.05  # Repère
var boarding_chance_max: float = 0.95  # Repère
## Attente de l'équipage repoussé avant un autre essai.
var boarding_retry_time: float = 15.0
var boarding_range: float = 11.0  # Repère
## Abordage à la chaloupe : un baleinier envoie ses baleinières à `boat_boarding_range`, et
## s'arrête à `boat_boarding_halt`, hors de portée d'un abordage. Au-delà de
## `boat_boarding_reach`, elles ne rattrapent plus leur cible.
var boat_boarding_range: float = 30.0
var boat_boarding_halt: float = 20.0  # Repère
var boat_boarding_reach: float = 40.0

# Europe
var voyage_time: float = 60.0
var europe_edge_width: float = 54.0  # Repère : largeur de la bande de départ

# Soldats
var soldiers_per_unit: int = 6  # Repère
var max_soldiers: int = 3  # Repère : unités par joueur
var soldiers_cost: Dictionary[int, int] = {Goods.FOOD: 2, Goods.GUNPOWDER: 1}  # Repère
## Unités spéciales : effectif, prix, et niveau de caserne qu'elles demandent.
var special_unit_sizes: Dictionary[int, int] = {
	SoldiersWeapon.CANNON: 4, SoldiersWeapon.PIKE: 6, SoldiersWeapon.POWDER_BARREL: 4,
	SoldiersWeapon.WAR_CLUB: 1, SoldiersWeapon.MARMOSETS: 1,
}  # Repère
var special_unit_costs: Dictionary[int, Dictionary] = {
	SoldiersWeapon.CANNON: _cost({Goods.FOOD: 2, Goods.STONE: 2, Goods.GUNPOWDER: 1}),
	SoldiersWeapon.PIKE: _cost({Goods.FOOD: 2, Goods.WOOD: 1, Goods.STONE: 1}),
	SoldiersWeapon.POWDER_BARREL: _cost({Goods.FOOD: 2, Goods.WOOD: 1, Goods.GUNPOWDER: 1}),
	SoldiersWeapon.MARMOSETS: _cost({Goods.HAPPINESS: 10, Goods.FOOD: 2}),
}  # Repère
var special_unit_level: int = 2
## Guerrier perroquet, l'unité que recrute tout village. Il en faut plusieurs pour prendre un
## port, et ils y mettent plus de temps.
var warrior_cost: Dictionary[int, int] = {Goods.HAPPINESS: 5, Goods.FOOD: 1}  # Repère
var warriors_to_capture: int = 3
var warriors_capture_slowdown: float = 2.0
## Troupe de ouistitis des Indigènes : ceux du départ, ceux que chaque niveau d'un camp de
## dressage permet d'ajouter, temps et prix pour en dresser un.
var starting_marmosets: int = 4
var marmosets_per_camp_level: int = 4
var training_time: float = 240.0
var training_cost: Dictionary[int, int] = {Goods.FOOD: 1}
## Combien font travailler une exploitation ou un chantier à la vitesse des autres camps, et
## combien au plus y travaillent.
var marmosets_at_full_pace: int = 2
var marmosets_at_most: int = 4
## Vol par les ouistitis d'un dresseur : combien il en a et combien de cargaisons il porte,
## jusqu'où il les envoie, temps pour fouiller un port, abri de ce port ensuite.
var marmosets_per_trainer: int = 2
var trainer_loot: int = 2
var marmoset_speed: float = 9.0  # Repère
var theft_range: float = 60.0  # Repère
var theft_time: float = 5.0  # Repère
var theft_delay: float = 60.0  # Repère
## Pour chaque cargaison volée ramenée au village.
var theft_points: int = 25  # Repère
var theft_happiness: int = 1  # Repère
## Baril des artificiers : mèche, dégâts sur le bâtiment, attente avant d'en poser un autre,
## et distance où un défenseur l'éteint.
var barrel_fuse_time: float = 3.0
var barrel_damage: float = 45.0  # Repère
var barrel_reload_time: float = 12.0  # Repère
var barrel_snuff_range: float = 5.0  # Repère
var soldiers_vision: float = 60.0  # Repère : à terre
## Combat à terre. Part d'ennemi abattu par soldat à chaque salve, et dégâts de chacun
## sur une coque.
var soldiers_range: float = 22.0  # Repère
var soldiers_reload_time: float = 4.0  # Repère
var soldiers_hit_share: float = 0.2  # Repère
var soldiers_ship_damage: float = 1.0  # Repère
## Armes : ce que chacune multiplie. Un mousquet garde les valeurs ci-dessus.
var weapon_effects: Dictionary[int, Dictionary] = {
	SoldiersWeapon.MUSKET: {},
	SoldiersWeapon.GRENADES: {
		&"range": 0.55, &"reload": 1.25, &"hit": 0.75, &"ship": 2.0, &"building": 3.75,
	},
	SoldiersWeapon.ARQUEBUS: {&"range": 0.9, &"reload": 1.25, &"hit": 1.4},
	SoldiersWeapon.SWORD: {
		&"range": 0.23, &"reload": 0.5, &"building": 0.5, &"speed": 1.2,
	},
	SoldiersWeapon.LONG_RIFLE: {&"range": 1.25, &"reload": 1.25},
	SoldiersWeapon.SABRE: {
		&"range": 0.23, &"reload": 0.5, &"hit": 0.9, &"building": 0.5, &"speed": 1.3,
	},
	# `close` : effet sur ce qui est tout près. `blade` : contre une épée ou un sabre.
	# `wounds` : part des coups reçus.
	SoldiersWeapon.CANNON: {
		&"range": 1.6, &"reload": 2.0, &"hit": 3.0, &"close": 0.1, &"building": 10.0, &"ship": 8.0,
		&"speed": 0.6,
	},
	SoldiersWeapon.PIKE: {
		&"range": 0.23, &"reload": 0.5, &"hit": 0.5, &"blade": 2.0, &"wounds": 0.8, &"building": 0.5,
		&"speed": 0.7,
	},
	SoldiersWeapon.POWDER_BARREL: {&"range": 0.23, &"reload": 0.5, &"hit": 0.8, &"speed": 1.4},
	# Un homme seul qui en vaut deux : il frappe double et reçoit moitié moins.
	SoldiersWeapon.WAR_CLUB: {
		&"range": 0.23, &"reload": 0.5, &"hit": 2.0, &"wounds": 0.5, &"building": 0.5, &"speed": 1.2,
	},
	SoldiersWeapon.MARMOSETS: {&"range": 0.0, &"hit": 0.0, &"ship": 0.0, &"building": 0.0},
}  # Repère
## Des tireurs attaqués au contact se défendent à la baïonnette ou à la crosse : même force qu'au
## tir, en coups plus rapprochés. Des canonniers n'ont que leurs outils.
var hand_to_hand: Dictionary[StringName, float] = {&"range": 0.25, &"reload": 0.5, &"hit": 0.5}
var hand_to_hand_gunners: float = 0.25  # Repère
## Le temps de se mettre en garde, au plus, quand l'ennemi arrive.
var guard_time: float = 0.8
## Trou d'un boulet à terre : rayon et profondeur du premier coup, puis la profondeur que des tirs
## répétés ne dépassent pas.
var ball_hole_radius: float = 1.0  # Repère
var ball_hole_depth: float = 0.26  # Repère
var deepest_hole: float = 1.5
## Tranchée : sa longueur, sa demi-largeur, et le temps de la creuser. Chaque coup de pelle, par
## seconde, ôte cette profondeur, de moins en moins jusqu'à la plus grande.
var trench_length: float = 3.6  # Repère
var trench_radius: float = 0.7
## Deux tranchées creusées en même temps se rejoignent si leurs bouts sont si près.
var trench_link: float = 3.0
var trench_time: float = 10.0  # Repère
var trench_stroke: float = 0.085
var trench_deepest: float = 0.95
## Un creux de cette profondeur cache tout ce qu'il peut. Part des balles et boulets qui touchent
## encore, et part de la vitesse de marche qui reste.
var full_cover_depth: float = 0.6
var cover_hit: float = 0.4  # Repère
var hollow_speed: float = 0.6  # Repère
## Arbres brisés si près d'un impact.
var ball_tree_reach: float = 2.2  # Repère
## Plus bas, la vague efface tout. Au-delà de ce nombre de carrés remués, le sol ne change plus.
var lowest_dug_ground: float = 1.0
var ground_patch_limit: int = 800
## Pilonnage de la terre par un navire. Un boulet tombe jusqu'à cette distance du point visé, de
## tout près puis à bout de portée. Il touche les unités à cette distance de l'impact, et y abat
## tant de soldats.
var bombard_scatter := Vector2(2.5, 6.0)  # Repère
var bombard_blast: float = 2.2  # Repère
var bombard_soldiers_hit: float = 1.2  # Repère
## Un boulet de campagne tombe jusqu'à cette distance de sa cible.
var cannon_scatter: float = 2.5  # Repère
## Sous cette distance, un canon pointe mal.
var cannon_close_range: float = 12.0  # Repère
## Expérience : un point par soldat abattu, davantage pour un bâtiment ou un navire
## achevé. Points à atteindre pour les niveaux 2 et 3, et force gagnée à chaque niveau.
var soldiers_level_experience: Array[int] = [4, 10]  # Repère
var soldiers_strength_per_level: float = 0.15  # Repère
var soldiers_wreck_experience: int = 2  # Repère
## Renforts : prix et délai de chaque soldat. Distance à la caserne, aussi pour les armes.
var soldiers_refill_cost: Dictionary[int, int] = {Goods.FOOD: 1}  # Repère
var soldiers_refill_time: float = 6.0  # Repère
var soldiers_refill_range: float = 30.0  # Repère
## Charrettes : vitesse, vitesse de fuite, et temps avant qu'elles reviennent après une
## attaque.
var cart_speed: float = 2.0  # Repère
var cart_flee_speed: float = 6.0  # Repère
var cart_shelter_time: float = 60.0
## Charrettes de chantier d'un port, selon son niveau, et secondes entre deux départs.
var site_carts: Array[int] = [2, 3, 4, 5, 6]  # Repère
var cart_departure_gap: float = 1.5  # Repère
## Une nouvelle alerte seulement après ce temps, ou à cette distance de la dernière.
var alert_delay: float = 20.0  # Repère
var alert_distance: float = 60.0  # Repère
## En marchant ; ils courent seulement si le joueur le demande.
var soldiers_speed: float = 2.0
var soldiers_run_factor: float = 2.5  # Repère : en courant, plus vite qu'une charrette
## Entre un navire et la plage où l'on embarque ou débarque.
var landing_range: float = 25.0  # Repère
## Autour de la côte visée, là où l'on cherche une plage.
var beach_search_range: float = 60.0  # Repère

# Vent
## Part de vitesse gagnée vent arrière, et perdue vent de face.
var wind_effect: float = 0.25  # Repère
var wind_change_time: float = 90.0  # Repère
## Durée d'un changement, et angles du plus petit et du plus grand.
var wind_turn_time: float = 15.0  # Repère
var wind_turn_min: float = PI / 4.0  # Repère
var wind_turn_max: float = PI * 0.8  # Repère
## Dérive d'un petit navire vide, en unités par seconde, et distance d'une côte où il reste au
## mouillage : au moins `landing_range`, pour que des soldats puissent le rejoindre.
var drift_speed: float = 0.6  # Repère
var mooring_distance: float = 30.0  # Repère

# Tempêtes
var storm_count: int = 2  # Repère : au plus à la fois
## Distance que le contour ne dépasse jamais, et part de ce rayon à la naissance.
var storm_radius: float = 135.0  # Repère
var storm_birth_size: float = 0.3  # Repère
var storm_speed_factor: float = 0.5  # Repère
var storm_speed: float = 6.5  # Repère : plus lente qu'un navire, qui peut l'éviter
## Changement de cap le plus rapide, en radians par seconde.
var storm_turn: float = 0.03  # Repère
var storm_duration: float = 120.0  # Repère
## Parts de la durée passées à se former et à se dissiper.
var storm_forming_share: float = 0.25  # Repère
var storm_fading_share: float = 0.3  # Repère
## Calme entre deux gros temps, et attente la plus longue entre deux tempêtes d'un même gros temps.
var storm_calm_min: float = 20.0  # Repère
var storm_calm_max: float = 45.0  # Repère
var storm_gap_max: float = 40.0  # Repère


func wake_duration(is_wide: bool) -> float:
	return wake_loaded_duration if is_wide else wake_empty_duration


func wake_width(is_wide: bool) -> float:
	return wake_loaded_width if is_wide else wake_empty_width


## Navires que reçoit ce camp au départ, en plus de son navire amiral. Les Indigènes n'ont que
## des pirogues.
func starting_fleet_of(faction: int) -> Array[int]:
	if faction != Faction.ISLANDER:
		return starting_fleet
	return starting_fleet.filter(
		func(ship_class: int) -> bool: return ship_class == ShipClass.SMALL
	)


static func trial() -> Balance:
	var balance := Balance.new()
	balance.is_trial = true
	balance.harvest_time /= TRIAL_SPEED
	balance.happiness_time /= TRIAL_SPEED
	balance.happiness_exploitation_time /= TRIAL_SPEED
	balance.starting_happiness = TRIAL_RESERVE
	balance.training_time /= TRIAL_SPEED
	balance.feast_time /= TRIAL_SPEED
	balance.indigo_time /= TRIAL_SPEED
	balance.ship_build_time /= TRIAL_SPEED
	for level: int in MAX_LEVEL:
		balance.shipyard_build_time[level] /= TRIAL_SPEED
		balance.refining_time[level] /= TRIAL_SPEED
	for step: int in MAX_LEVEL - 1:
		balance.upgrade_time[step] /= TRIAL_SPEED
	balance.tree_regrowth_time /= TRIAL_SPEED
	balance.herd_return_time /= TRIAL_SPEED
	balance.whale_return_time /= TRIAL_SPEED
	balance.whale_away_time /= TRIAL_SPEED
	balance.building_time /= TRIAL_SPEED
	balance.flagship_rebuild_time /= TRIAL_SPEED
	balance.flagship_free_rebuild_time /= TRIAL_SPEED
	balance.opening_time /= TRIAL_SPEED
	balance.extension_base_time /= TRIAL_SPEED
	balance.sawmill_time /= TRIAL_SPEED
	balance.port_founding_time /= TRIAL_SPEED
	balance.voyage_time /= TRIAL_SPEED
	balance.cart_shelter_time /= TRIAL_SPEED
	balance.commission_delay /= TRIAL_SPEED
	balance.trader_quay_time /= TRIAL_SPEED
	balance.quest_slice /= TRIAL_SPEED
	balance.quest_earliest /= TRIAL_SPEED
	balance.quest_gap /= TRIAL_SPEED
	balance.company_delay /= TRIAL_SPEED
	balance.smuggler_delay /= TRIAL_SPEED
	balance.deserters_delay /= TRIAL_SPEED
	balance.treasure_fleet_delay /= TRIAL_SPEED
	balance.relic_first_delay /= TRIAL_SPEED
	balance.relic_delay /= TRIAL_SPEED
	balance.storm_duration /= TRIAL_SPEED
	balance.storm_calm_min /= TRIAL_SPEED
	balance.storm_calm_max /= TRIAL_SPEED
	balance.storm_gap_max /= TRIAL_SPEED
	balance.wind_change_time /= TRIAL_SPEED
	balance.wind_turn_time /= TRIAL_SPEED
	balance.day_duration /= TRIAL_SPEED
	balance.night_duration /= TRIAL_SPEED
	balance.twilight_duration /= TRIAL_SPEED
	balance.max_stockpile = TRIAL_MAX_STOCKPILE
	balance.starting_reserve = TRIAL_RESERVE
	balance.starting_fleet = TRIAL_FLEET
	balance.has_whales_near_ports = true
	balance.starting_clearing = TRIAL_CLEARING
	return balance


## Garde le type du dictionnaire, perdu quand il est rangé dans un autre.
static func _cost(goods: Dictionary[int, int]) -> Dictionary[int, int]:
	return goods


func cart_speed_of(player_id: int) -> float:
	return cart_speed * skill_factor(player_id, &"cart_speed")


## Durée d'une cargaison au niveau 1, trajet de la charrette compris.
func whole_loading_time(goods: int) -> float:
	if goods == Goods.INDIGO:
		return indigo_time
	return sawmill_time if goods == Goods.WOOD else harvest_time


## Travail d'une cargaison au bout d'une route de cette longueur. Une route plus longue
## laisse moins de temps sur place : la durée totale est la même. Une charrette plus
## rapide que l'ordinaire fait donc gagner du temps. `pace` : voir `Troop.pace`.
func loading_time_of(
	port: Port, goods: int, road_length: float, house_level: int = 1, mill_level: int = 0,
	pace: float = 1.0
) -> float:
	return maxf(
		(
			whole_loading_time(goods)
			/ (port.harvest_speed(self, goods, house_level, mill_level) * pace)
			- 2.0 * road_length / cart_speed
		),
		shortest_loading_time
	)


## Niveau atteint, à partir de 1, avec un seuil par niveau suivant.
static func level_for(experience: int, thresholds: Array[int]) -> int:
	var level: int = 1
	for threshold: int in thresholds:
		level += int(experience >= threshold)
	return level


func quest_kind(id: StringName) -> QuestKind:
	return quests[quests.find_custom(func(kind: QuestKind) -> bool: return kind.id == id)]


func soldiers_highest_level() -> int:
	return soldiers_level_experience.size() + 1


## Ressources manquantes que remplace 1 or dans un prix, sans hôtel des monnaies.
func gold_worth_of(player_id: int) -> int:
	return pirate_gold_worth if factions.get(player_id) == Faction.PIRATE else 0


## Ce que les compétences de ce joueur multiplient, ou 1.
func skill_factor(player_id: int, effect: StringName) -> float:
	var factor: float = 1.0
	for skill_id: StringName in skills.get(player_id, []):
		factor *= skill_list[skill_id].factors.get(effect, 1.0)
	return factor


## Ce que les compétences de ce joueur ajoutent, ou 0.
func skill_bonus(player_id: int, effect: StringName) -> int:
	var bonus: int = 0
	for skill_id: StringName in skills.get(player_id, []):
		bonus += skill_list[skill_id].bonuses.get(effect, 0)
	return bonus


## Compétences qu'offre un étage de cette spécialité.
func skills_in(specialty: int, stage: int) -> Array[Skill]:
	return skill_list.values().filter(
		func(skill: Skill) -> bool: return skill.stage == stage and specialty in skill.specialties
	)


## Combien ce joueur en a déjà de cet étage.
func learned_in(player: Player, stage: int) -> int:
	return player.skills.filter(
		func(skill_id: StringName) -> bool: return skill_list[skill_id].stage == stage
	).size()


## Valeur de ce navire pour une statistique de `ShipStats` : son type, ses modules, le poids de
## ses canons, puis les compétences de son joueur.
func factor_of(ship: Ship, stat: StringName) -> float:
	var stats: ShipStats = (
		ship_stats[ship.type] if stat == &"boarding_time" else stats_of(ship)
	)
	var factor: float = stats.get(stat)
	for module: int in ship.modules:
		factor *= module_effects[module].get(stat, 1.0)
	if stat == &"speed":
		factor *= 1.0 + ship.upgrades.count(ShipUpgrade.WINDWARD) * upgrade_speed
		factor *= 1.0 - ship.gun_count() * gun_weight
	return factor * ship_skill_factor(ship, stat)


## Part de cette statistique qui vient des compétences de son joueur.
func ship_skill_factor(ship: Ship, stat: StringName) -> float:
	return skill_factor(ship.owner_id, stat)


func level_experience_of(ship: Ship) -> Array[int]:
	if ship.is_fishing_boat():
		return []
	return whaler_level_experience if ship.ship_class == ShipClass.WHALER else ship_level_experience


## Part de vitesse que son niveau lui donne en plus.
func level_speed_of(ship: Ship) -> float:
	return mini(ship.level - 1, ship_level_experience.size()) * ship_speed_per_level


func stats_of(ship: Ship) -> ShipStats:
	if ship.ship_class == ShipClass.NONE:
		return ship_stats[ship.type]
	if ship.ship_class == ShipClass.SMALL and ship.is_pirogue():
		return outrigger_stats
	return class_stats[ship.ship_class]


func length_of(ship: Ship) -> float:
	return ship_length * class_sizes[ship.ship_class]


func beam_of(ship: Ship) -> float:
	return ship_beam * class_sizes[ship.ship_class]


func max_hull_of(ship: Ship) -> float:
	return max_hull * factor_of(ship, &"hull")


func gun_reload_time_of(ship: Ship) -> float:
	return (
		gun_reload_time * factor_of(ship, &"gun_reload")
		* pow(upgrade_gun_reload, ship.upgrades.count(ShipUpgrade.RAPID_FIRE))
	)


## Canons que ce navire peut porter.
func gun_limit_of(ship: Ship) -> int:
	return stats_of(ship).guns


## Canons d'un navire qui arrive déjà armé : tout ce qu'il peut porter, à courte portée.
func standard_guns(ship: Ship, faction: int) -> Dictionary[int, int]:
	var guns: Dictionary[int, int] = {}
	if gun_limit_of(ship) > 0:
		guns[GunType.of_faction(faction)[0]] = gun_limit_of(ship)
	return guns


## Tirs que contient sa soute à armement.
func magazine_of(ship: Ship) -> int:
	return gun_limit_of(ship) * shots_per_gun


## Un navire qui arrive déjà armé : ses canons, et une soute pleine de poudre et de boulets
## pleins.
func arm(ship: Ship, faction: int) -> void:
	ship.guns = standard_guns(ship, faction)
	ship.powder = magazine_of(ship)
	ship.shots.clear()
	if ship.powder > 0:
		ship.shots[Ammo.ROUND_SHOT] = ship.powder


## Portée et dégâts de ce canon.
func stats_of_gun(gun: int) -> GunStats:
	return gun_stats[GunType.range_of(gun)]


## Canons d'un flanc, par sorte.
func broadside_of(ship: Ship) -> Dictionary[int, int]:
	var guns: Dictionary[int, int] = ship.guns.duplicate()
	for gun: int in guns:
		guns[gun] = ceili(guns[gun] / 2.0)
	return guns


## Au-delà, ce canon ne tire pas.
func gun_reach(ship: Ship, gun: int) -> float:
	return stats_of_gun(gun).reach * factor_of(ship, &"gun_reach")


## Portée du canon de ce navire qui tire le plus loin, ou 0 sans canon.
func gun_reach_of(ship: Ship) -> float:
	var reach: float = 0.0
	for gun: int in ship.guns:
		reach = maxf(reach, gun_reach(ship, gun))
	return reach


## Vrai si les canons de ce flanc peuvent se pointer vers ce lieu, à n'importe quelle distance.
func flank_covers(ship: Ship, place: Vector2, to_larboard: bool) -> bool:
	var side: Vector2 = ship.larboard() if to_larboard else -ship.larboard()
	return absf(side.angle_to(place - ship.position)) <= broadside_arc / 2.0 + 0.0001


## Vrai si l'un des deux flancs couvre ce lieu.
func is_abeam(ship: Ship, place: Vector2) -> bool:
	return flank_covers(ship, place, ship.is_larboard_of(place))


## Vrai si ce canon a toute sa chance de toucher à cette distance.
func is_good_gun_distance(ship: Ship, gun: int, distance: float) -> bool:
	return (
		distance >= stats_of_gun(gun).good_min
		and distance <= stats_of_gun(gun).good_max * factor_of(ship, &"gun_reach")
	)


## Chance de toucher d'un boulet de ce canon, de 0 à 1.
func hit_chance(ship: Ship, gun: int, distance: float) -> float:
	if distance > gun_reach(ship, gun):
		return 0.0
	var chance: float = clampf(hit_chance_base + (ship.level - 1) * hit_level_chance, 0.0, 1.0)
	chance *= 1.0 - ship.shaken
	if not is_good_gun_distance(ship, gun, distance):
		chance *= hit_bad_distance
	var helpful: int = (
		ShipUpgrade.GENEROUS_POWDER if distance <= close_distance else ShipUpgrade.BALLISTICS
	)
	if ship.anchor >= 1.0:
		chance += anchor_hit_chance
	return minf(chance + ship.upgrades.count(helpful) * upgrade_hit_chance, 1.0)


## Chance moyenne d'un boulet de ce navire à cette distance, tous canons à portée compris.
func broadside_chance(ship: Ship, distance: float) -> float:
	var count: int = 0
	var sum: float = 0.0
	var guns: Dictionary[int, int] = broadside_of(ship)
	for gun: int in guns:
		if distance <= gun_reach(ship, gun):
			count += guns[gun]
			sum += guns[gun] * hit_chance(ship, gun, distance)
	return sum / count if count > 0 else 0.0


## La même chance, sur une baleine.
func whale_shot_chance(ship: Ship, distance: float) -> float:
	return broadside_chance(ship, distance) * whale_hit_share


## Dégâts d'un boulet qui touche.
func ball_damage(ship: Ship, gun: int, ammo: int, distance: float) -> float:
	var way: float = clampf(distance / gun_reach(ship, gun), 0.0, 1.0)
	var damage: float = (
		shot_damage * factor_of(ship, &"shot_damage") * gun_damage.get(gun, 1.0)
		* lerpf(stats_of_gun(gun).near_damage, stats_of_gun(gun).far_damage, way)
		* lerpf(ammo_damage[ammo][0] as float, ammo_damage[ammo][1] as float, way)
	)
	if distance <= close_distance:
		damage *= skill_factor(ship.owner_id, &"point_blank_damage")
	return damage


## Distance où ce navire se tient de sa cible : la bonne distance du plus grand nombre de
## ses canons.
func attack_distance_of(ship: Ship) -> float:
	if ship.guns.is_empty():
		return 0.0
	var main: int = ship.guns.find_key(ship.guns.values().max())
	return lerpf(
		stats_of_gun(main).good_min, stats_of_gun(main).good_max,
		chain_distance_share if ship.loaded_ammo() == Ammo.CHAIN_SHOT else attack_distance_share
	)


func ship_vision_of(ship: Ship) -> float:
	return ship_vision * skill_factor(ship.owner_id, &"ship_vision")


## Chance que ce navire, d'un joueur de ce camp, prenne cette cible au bout du contact.
func boarding_chance(ship: Ship, faction: int, target: Ship) -> float:
	var chance: float = (
		boarding_chance_base + (ship.level - target.level) * boarding_chance_per_level
		+ skill_bonus(ship.owner_id, &"boarding_chance") / 100.0
		+ UniqueBuilding.rested_crew_chance(self, ship)
	)
	if faction == Faction.PIRATE:
		chance += boarding_chance_pirate
	if ship.ship_class == ShipClass.WHALER:
		chance += boarding_chance_whaler
	if ship.is_pirogue():
		chance += boarding_chance_pirogue
	if ShipModule.GRAPNELS in ship.modules:
		chance += grapnels_boarding_chance
	return clampf(chance, boarding_chance_min, boarding_chance_max)


func boarding_time_of(ship: Ship) -> float:
	return boarding_time * factor_of(ship, &"boarding_time")


## Valeur que l'arme de cette unité multiplie : `range`, `reload`, `hit`, `ship`,
## `building`, `speed`, `close`, `blade` ou `wounds`.
func weapon_factor(soldiers: Soldiers, stat: StringName) -> float:
	return weapon_effects[soldiers.weapon].get(stat, 1.0)


## Effectif complet de cette unité.
func unit_size_of(soldiers: Soldiers) -> int:
	return special_unit_sizes.get(soldiers.weapon, soldiers_per_unit)


func soldiers_range_of(soldiers: Soldiers) -> float:
	return soldiers_range * weapon_factor(soldiers, &"range")


func soldiers_reload_time_of(soldiers: Soldiers) -> float:
	if soldiers.is_hand_to_hand:
		return soldiers_reload_time * hand_to_hand[&"reload"]
	return soldiers_reload_time * weapon_factor(soldiers, &"reload")


func soldiers_speed_of(soldiers: Soldiers) -> float:
	return (
		soldiers_speed * weapon_factor(soldiers, &"speed")
		* skill_factor(soldiers.owner_id, &"soldiers_speed")
	)


## Force d'une salve : des soldats aguerris comptent pour plus que leur nombre.
func soldiers_strength(soldiers: Soldiers) -> float:
	return (
		soldiers.count * (1.0 + soldiers_strength_per_level * (soldiers.level - 1))
		* skill_factor(soldiers.owner_id, &"soldiers_strength")
	)


## Unités de soldats que ce joueur peut avoir, à terre et en mer.
func max_soldiers_of(player_id: int) -> int:
	return max_soldiers + skill_bonus(player_id, &"max_soldiers")


## Niveau de caserne que demande une unité spéciale de ce joueur.
func special_unit_level_of(player_id: int) -> int:
	return special_unit_level + skill_bonus(player_id, &"special_unit_level")


func holds_of(ship: Ship) -> int:
	if ship.is_raft:
		return 0
	return (
		stats_of(ship).holds + ship.modules.count(ShipModule.LARGE_HOLD) * large_hold
		+ ship.upgrades.count(ShipUpgrade.HOLD) * upgrade_hold
	)


## Cargaisons de cette ressource dans une place de cale.
func units_per_hold(goods: int) -> int:
	return bulk_per_hold if goods in Goods.BULK else 1


func whale_level(escapes: int) -> int:
	return 1 + whale_level_escapes.filter(func(needed: int) -> bool: return escapes >= needed).size()


## Chance que les baleinières de ce navire harponnent cette baleine, de 0 à 1.
func harpoon_chance(ship: Ship, whale: Whale) -> float:
	var chance: float = clampf(
		harpoon_chance_base + (ship.level - whale.level) * harpoon_level_chance
		+ ship.upgrades.count(ShipUpgrade.HARPOON) * upgrade_harpoon, 0.0, 1.0
	)
	return chance if is_good_harpoon_distance(ship, whale) else chance * harpoon_bad_distance


## Chance qu'un filet lancé d'ici prenne du poisson.
func net_chance_from(ship: Ship, shoal: FishShoal) -> float:
	return net_chance * (1.0 if is_good_net_distance(ship, shoal) else net_bad_distance)


func is_good_net_distance(ship: Ship, shoal: FishShoal) -> bool:
	var distance: float = ship.position.distance_to(shoal.position)
	return distance >= net_good_min and distance <= net_good_max


func is_good_harpoon_distance(ship: Ship, whale: Whale) -> bool:
	var distance: float = ship.position.distance_to(whale.position)
	return distance >= harpoon_good_min and distance <= harpoon_good_max


func flensing_time_of(whale: Whale) -> float:
	return flensing_time + (whale.level - 1) * flensing_level_time


func points_of_whale(whale: Whale) -> int:
	return whale_points + whale.level * whale_level_points


## Tout ce que donne une baleine, l'huile d'abord : elle seule rapporte des points.
func whale_goods(whale: Whale) -> Array[int]:
	var found: Array[int] = []
	for goods: int in [Goods.WHALE_OIL, Goods.FOOD]:
		var count: int = (whale_oil if goods == Goods.WHALE_OIL else whale_food)[whale.breed]
		if goods == WhaleBreed.MAIN_GOODS[whale.breed]:
			count += (whale.level - 1) * whale_level_goods
		for _cargo: int in count:
			found.append(goods)
	return found


func building_cost(building: int) -> Dictionary[int, int]:
	match building:
		Building.WAREHOUSE:
			return warehouse_cost
		Building.SHIPYARD:
			return shipyard_cost
		Building.SAWMILL:
			return sawmill_cost
		Building.FISHING_HUT:
			return fishing_hut_cost
		Building.DISTILLERY:
			return distillery_cost
		Building.CLOTH_WORKSHOP:
			return cloth_workshop_cost
		Building.POWDER_MILL:
			return powder_mill_cost
		Building.FUR_HOUSE:
			return fur_house_cost
		Building.MISSION:
			return mission_cost
		Building.ROYAL_ARSENAL:
			return royal_arsenal_cost
		Building.MINT:
			return mint_cost
		Building.WRECKERS_LIGHT:
			return wreckers_light_cost
		Building.LIGHTHOUSE:
			return lighthouse_cost
		Building.TRADING_POST:
			return trading_post_cost
		Building.FORT:
			return fort_cost
		Building.TAVERN:
			return tavern_cost
		Building.SMUGGLERS_POST:
			return smugglers_post_cost
	return tower_cost


## Prix d'une remise à neuf, sachant ce qui a déjà été payé d'avance.
func repair_price(ship: Ship) -> Dictionary[int, int]:
	var times: int = repairs_needed(ship)
	return Cost.repeated(repair_cost, times) if times > 0 else ({} as Dictionary[int, int])


## Combien de fois payer `repair_cost` pour finir de réparer ce navire.
func repairs_needed(ship: Ship) -> int:
	return ceili(
		(max_hull_of(ship) - ship.hull - ship.repair_credit) / repair_hull_of(ship.owner_id) - 0.001
	)


## Points de coque que ce joueur répare pour `repair_cost`.
func repair_hull_of(player_id: int) -> float:
	return repair_hull + skill_bonus(player_id, &"repair_hull")


## Temps d'un navire de ce joueur, dans un chantier naval de ce niveau ou, à 0, sans lui.
func ship_build_time_at(player_id: int, shipyard: int) -> float:
	return (
		(shipyard_build_time[shipyard - 1] if shipyard > 0 else ship_build_time)
		/ skill_factor(player_id, &"ship_build_speed")
	)


func refining_time_at(player_id: int, level: int) -> float:
	return refining_time[level - 1] / skill_factor(player_id, &"refining_speed")


## Cargaisons qu'un contrebandier achète à ce joueur, et temps entre deux passages.
func smuggler_load_of(player_id: int) -> int:
	return smuggler_load + skill_bonus(player_id, &"smuggler_load")


func smuggler_delay_of(player_id: int) -> float:
	return smuggler_delay / skill_factor(player_id, &"smuggler_frequency")


## Durée d'un chantier de ce port, s'il prend `time` aux autres.
func work_time_of(port: Port, time: float) -> float:
	return time / (
		skill_factor(port.owner_id, &"work_speed") * (1.0 + bakery_speed_at(port.bakery_level))
	)


## Ce qu'il faut à ce camp pour fabriquer une cargaison de `product`.
func recipe(product: int, faction: int) -> Dictionary[int, int]:
	match product:
		Goods.RUM:
			return rum_recipe
		Goods.CLOTH:
			return cloth_recipe if Faction.is_merchant(faction) else pirate_cloth_recipe
	return gunpowder_recipe


## Cargaisons qu'une réserve de ce niveau garde. Sans elle, les ouvriers attendent la charrette.
func reserve_limit_at(level: int) -> int:
	return reserve_limits[level - 1] if level > 0 else 0


func nursery_speed_at(level: int) -> float:
	return nursery_speed[level - 1] if level > 0 else 0.0


func bakery_speed_at(level: int) -> float:
	return bakery_speed[level - 1] if level > 0 else 0.0


func bakery_soldier_discount_at(level: int) -> int:
	return bakery_soldier_discount[level - 1] if level > 0 else 0


func school_experience_at(level: int) -> int:
	return school_experience[level - 1] if level > 0 else 0


func carpentry_bonus_at(level: int) -> float:
	return carpentry_bonus[level - 1] if level > 0 else 0.0


func runners_night_share_at(level: int) -> float:
	return runners_night_share[level - 1] if level > 0 else 0.0


func mill_speed_at(level: int) -> float:
	return mill_speed[level - 1] if level > 0 else 0.0


## Prix d'une extension pour passer au niveau suivant, 0 s'il reste à bâtir.
func extension_cost(level: int) -> Dictionary[int, int]:
	return extension_base_cost if level == 0 else upgrade_cost(Building.HOUSE, level)


func extension_time(level: int) -> float:
	return extension_base_time if level == 0 else upgrade_time[level - 1]


## Ce que ce camp paie pour passer au niveau suivant.
func upgrade_price(building: int, level: int, faction: int) -> Dictionary[int, int]:
	var price: Dictionary[int, int] = Cost.for_faction(upgrade_cost(building, level), faction)
	var late: int = level - (MAX_LEVEL - late_upgrade_happiness.size())
	if faction == Faction.ISLANDER and late >= 0:
		price[Goods.HAPPINESS] = late_upgrade_happiness[late]
	return price


## Prix pour passer au niveau suivant. `Building.NONE` : le port lui-même.
func upgrade_cost(building: int, level: int) -> Dictionary[int, int]:
	var costs: Array[Dictionary] = port_upgrade_cost
	match building:
		Building.WAREHOUSE:
			costs = warehouse_upgrade_cost
		Building.SHIPYARD:
			costs = shipyard_upgrade_cost
		Building.TOWER:
			costs = tower_upgrade_cost
		Building.HOUSE, Building.SAWMILL, Building.FISHING_HUT:
			costs = exploitation_upgrade_cost
		Building.DISTILLERY, Building.CLOTH_WORKSHOP, Building.POWDER_MILL:
			costs = refinery_upgrade_cost
		Building.FORT, Building.TAVERN:
			costs = barracks_upgrade_cost
	if building in [
		Building.TRADING_POST, Building.LIGHTHOUSE, Building.SMUGGLERS_POST,
	] or Building.UNIQUE.has(building):
		costs = unique_upgrade_cost
	if building != Building.NONE:
		costs = costs + late_upgrade_cost
	var cost: Dictionary[int, int] = {}
	cost.assign(costs[level - 1])
	return cost


func port_cannon_reload_time_of(player_id: int) -> float:
	return port_cannon_reload_time * skill_factor(player_id, &"port_reload")


func building_solidity(player_id: int, level: int) -> float:
	return (
		(building_base_solidity + building_solidity_per_level * (level - 1))
		* skill_factor(player_id, &"solidity")
	)


## Prix pour rendre à un bâtiment toute la solidité perdue.
func building_repair_price(lost: float) -> Dictionary[int, int]:
	var price: Dictionary[int, int] = {}
	for goods: int in building_repair_cost:
		price[goods] = building_repair_cost[goods] * maxi(
			ceili(lost / building_repair_step - 0.001), 1
		)
	return price


## Du milieu de ce bâtiment à ses murs.
func radius_of(building: int) -> float:
	return FORT_RADIUS if building == Building.FORT else building_radius


## Les arbres tombent jusque-là quand ses travaux commencent.
func felling_radius_of(building: int) -> float:
	if building == Building.FISHING_HUT:
		return fishing_clearing
	if building == Building.SAWMILL:
		return SawmillYard.RADIUS
	return FORT_GLACIS if building == Building.FORT else building_radius


## Distance au port où ce bâtiment peut se poser, au plus loin : vers les terres.
func building_reach(building: int) -> float:
	if Building.is_coastal(building):
		return coastal_reach
	return building_range + building_inland


## Exemplaires de ce bâtiment qu'un port peut avoir.
func building_limit(building: int) -> int:
	match building:
		Building.SAWMILL:
			return max_sawmills
	return 1


## Travail des ouvriers pour bâtir ceci : une exploitation demande moins de temps.
func building_time_of(port: Port, building: int) -> float:
	return work_time_of(
		port, opening_time if Building.is_exploitation(building) else building_time
	)


## Sans compter l'entrepôt : voir `Port.stockpile_limit`.
func stockpile_limit(port_level: int) -> int:
	return max_stockpile + stockpile_per_level * (port_level - 1)


func port_cannon_damage_at(port_level: int) -> float:
	return port_cannon_damage + port_cannon_damage_per_level * (port_level - 1)


func tier_for(score: int) -> Tier:
	var reached: Tier = tiers[0]
	for tier: Tier in tiers:
		if score >= tier.score:
			reached = tier
	return reached
