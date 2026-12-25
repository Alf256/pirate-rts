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


## Partie d'essai : attentes divisées et réserves pleines, pour tester vite.
const TRIAL_SPEED: float = 3.0
const TRIAL_RESERVE: int = 20
const TRIAL_MAX_STOCKPILE: int = 30
const TRIAL_CLEARING: float = 16.0

# Partie
var is_trial: bool = false
var target_score: int = 1000
var tiers: Array[Tier] = [
	Tier.new(0, 1, 2),
	Tier.new(50, 2, 2),
	Tier.new(200, 3, 3),
	Tier.new(400, 3, 4),
	Tier.new(600, 4, 5),
	Tier.new(800, 4, 6),
]

# Points
var export_points: int = 50
var boarding_points: int = 50
var stolen_cargo_points: int = 50

# Ports
## Trajet complet des colons : aller, récolte et retour.
var harvest_time: float = 240.0
var settlers_level_experience: Array[int] = [3, 8]  # Repère
var harvest_speed_per_level: float = 0.15  # Repère : part de vitesse gagnée à chaque niveau
var settlers_speed: float = 2.0  # Repère : 30 secondes jusqu'au gisement le plus lointain
var max_stockpile: int = 3
var stockpile_per_level: int = 1  # Repère : places gagnées à chaque niveau du port
var starting_stockpile: int = 1
## Départ du premier port : cargaisons de chaque ressource que son camp peut se
## procurer sans voler, et distance où ses arbres sont abattus. Rien hors d'une partie d'essai.
var starting_reserve: int = 0
var starting_clearing: float = 0.0
var ship_build_time: float = 90.0
## Un camp ne paie que les ressources qu'il peut se procurer sans voler : voir `Cost`.
var ship_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.FOOD: 2, Goods.STONE: 1}  # Repère
## Un arbre par colon fait une cargaison de bois. Travail de l'unité pour un arbre.
var trees_per_load: int = 4
var felling_time: float = 25.0  # Repère
## Travail d'une unité de colons pour un bâtiment.
var building_time: float = 90.0  # Repère
var warehouse_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.FURS: 1}  # Repère
var shipyard_cost: Dictionary[int, int] = {Goods.WOOD: 3, Goods.STONE: 1}  # Repère
var tower_cost: Dictionary[int, int] = {Goods.STONE: 2, Goods.GOLD: 2}  # Repère
var house_cost: Dictionary[int, int] = {Goods.WOOD: 2, Goods.FOOD: 1}  # Repère
## Place d'un bâtiment, choisie par le joueur : distance au port, rayon à dégager,
## hauteur du sol et écart de hauteur permis, distance à la mer d'un chantier naval.
var building_range: float = 26.0  # Repère
var building_radius: float = 2.2  # Repère
var port_radius: float = 7.5  # Repère
var building_lowest_ground: float = 0.3  # Repère
var building_steepest_ground: float = 1.2  # Repère
var shipyard_shore_range: float = 7.0  # Repère
## Chaque maison loge une unité de colons de plus.
var max_houses: int = 2
var warehouse_stockpile: int = 2  # Repère : places de plus pour chaque ressource
var shipyard_build_time: float = 60.0  # Repère : remplace `ship_build_time`
var port_founding_time: float = 10.0
var port_founding_range: float = 20.0  # Repère
var port_loading_range: float = 20.0  # Repère
var harvest_range: float = 60.0  # Repère : gisements qu'un port peut exploiter
var port_vision: float = 120.0  # Repère
var port_repair_range: float = 40.0  # Repère
## Gratuite, près d'un port : 12 minutes pour une coque entière.
var port_repair_per_second: float = 0.2  # Repère
## Sur ordre : un prix répare `repair_hull` points de coque. La toile s'y ajoutera
## quand un port saura en fabriquer (#138).
var repair_cost: Dictionary[int, int] = {Goods.WOOD: 1}  # Repère
var repair_hull: float = 50.0  # Repère
var paid_repair_per_second: float = 5.0  # Repère
var port_cannon_range: float = 50.0  # Repère
var port_cannon_damage: float = 5.0  # Repère
var port_cannon_damage_per_level: float = 2.5  # Repère
var port_cannon_reload_time: float = 5.0  # Repère

# Navires
## Place que prend un navire, voiles comprises : la taille des modèles.
var ship_length: float = 8.4
var ship_beam: float = 2.8
var max_hull: float = 150.0  # Repère
var ship_speed: float = 10.0  # Repère : 600 à 900 unités jusqu'à l'Europe
var ship_turn_rate: float = 0.8  # Repère, en radians par seconde
var ship_arrival_radius: float = 2.0  # Repère
var ship_coast_clearance: float = 11.0  # Repère : distance gardée avec les côtes
var formation_spacing: float = 18.0  # Repère : écart entre navires d'un groupe
var loaded_speed_factor: float = 0.75
var ship_vision: float = 90.0  # Repère
var ship_name_max_length: int = 20

# Expérience des ports : un point par cargaison produite, ou par navire construit
# chez les pirates. Points à atteindre pour les niveaux 2 et 3.
var port_level_experience: Array[int] = [3, 8]  # Repère

# Expérience des navires : un point par export, naufrage ou abordage réussi.
## Points à atteindre pour les niveaux 2 et 3.
var ship_level_experience: Array[int] = [2, 5]  # Repère
var ship_speed_per_level: float = 0.1  # Repère : part de vitesse gagnée à chaque niveau

# Combat
## Tir large : touche tous les ennemis proches, sur tout un côté du navire.
var wide_shot_damage: float = 12.0  # Repère
var wide_shot_reload_time: float = 6.0  # Pour chaque flanc
var wide_shot_range: float = 30.0
## Tir long : porte de `min` à `max` selon la charge, et touche le premier ennemi.
var long_shot_damage: float = 20.0  # Repère
var long_shot_charge_time: float = 2.0
var long_shot_min_range: float = 40.0
var long_shot_max_range: float = 90.0
var long_shot_reload_time: float = 5.0  # Repère
var long_shot_speed: float = 45.0  # Repère : 2 secondes pour la plus longue portée
var long_shot_radius: float = 3.0  # Repère : distance où les boulets touchent un navire
## Sans ordre depuis ce temps, un navire se sert seul de son tir large.
var self_defence_delay: float = 3.0  # Repère
var attack_distance: float = 20.0  # Repère, distance gardée pendant une attaque

# Abordage
var boarding_hull_ratio: float = 0.5
var boarding_time: float = 5.0
var boarding_range: float = 11.0  # Repère

# Europe
var voyage_time: float = 60.0
var europe_edge_width: float = 24.0  # Repère : largeur de la bande de départ

# Tempêtes
var storm_count: int = 2  # Repère
var storm_radius: float = 60.0  # Repère
var storm_speed_factor: float = 0.5  # Repère
var storm_speed: float = 4.0  # Repère : plus lente qu'un navire, qui peut l'éviter
var storm_duration: float = 90.0  # Repère


static func trial() -> Balance:
	var balance := Balance.new()
	balance.is_trial = true
	balance.harvest_time /= TRIAL_SPEED
	balance.ship_build_time /= TRIAL_SPEED
	balance.shipyard_build_time /= TRIAL_SPEED
	balance.felling_time /= TRIAL_SPEED
	balance.building_time /= TRIAL_SPEED
	balance.port_founding_time /= TRIAL_SPEED
	balance.voyage_time /= TRIAL_SPEED
	balance.storm_duration /= TRIAL_SPEED
	balance.max_stockpile = TRIAL_MAX_STOCKPILE
	balance.starting_reserve = TRIAL_RESERVE
	balance.starting_clearing = TRIAL_CLEARING
	return balance


func harvest_time_at(settlers_level: int) -> float:
	return harvest_time / _speed_at(settlers_level)


func felling_time_at(settlers_level: int) -> float:
	return felling_time / _speed_at(settlers_level)


## Niveau atteint, à partir de 1, avec un seuil par niveau suivant.
static func level_for(experience: int, thresholds: Array[int]) -> int:
	var level: int = 1
	for threshold: int in thresholds:
		level += int(experience >= threshold)
	return level


func building_cost(building: int) -> Dictionary[int, int]:
	match building:
		Building.WAREHOUSE:
			return warehouse_cost
		Building.SHIPYARD:
			return shipyard_cost
		Building.HOUSE:
			return house_cost
	return tower_cost


## Prix d'une remise à neuf, sachant ce qui a déjà été payé d'avance.
func repair_price(ship: Ship) -> Dictionary[int, int]:
	var times: int = ceili((max_hull - ship.hull - ship.repair_credit) / repair_hull - 0.001)
	var price: Dictionary[int, int] = {}
	if times > 0:
		for goods: int in repair_cost:
			price[goods] = repair_cost[goods] * times
	return price


## Exemplaires de ce bâtiment qu'un port peut avoir.
func building_limit(building: int) -> int:
	return max_houses if building == Building.HOUSE else 1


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


## Part de vitesse gagnée avec l'expérience.
func _speed_at(settlers_level: int) -> float:
	return 1.0 + harvest_speed_per_level * (settlers_level - 1)
