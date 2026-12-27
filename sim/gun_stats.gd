class_name GunStats
extends RefCounted
## Ce qui distingue une sorte de canon. Les distances sont en unités de carte.

## Bonne distance : en dehors, la chance de toucher est divisée.
var good_min: float = 0.0
var good_max: float = 0.0
## Au-delà, il ne tire pas.
var reach: float = 0.0
## Multiplie les dégâts d'un boulet, au départ puis au bout de la portée.
var near_damage: float = 1.0
var far_damage: float = 1.0


static func create(
	p_good_min: float, p_good_max: float, p_reach: float, p_near_damage: float,
	p_far_damage: float
) -> GunStats:
	var stats := GunStats.new()
	stats.good_min = p_good_min
	stats.good_max = p_good_max
	stats.reach = p_reach
	stats.near_damage = p_near_damage
	stats.far_damage = p_far_damage
	return stats
