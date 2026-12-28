class_name FactionModels
extends RefCounted
## Ports, bâtiments, ouvriers et soldats de chaque civilisation, fabriqués par `tools/models`.
## Les navires sont dans `ShipModels`.

const PORTS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/port_english.glb"),
	Faction.FRENCH: preload("res://assets/models/port_french.glb"),
	Faction.SPANISH: preload("res://assets/models/port_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/port_pirate.glb"),
}
const BUILDINGS: Dictionary[int, Dictionary] = {
	Building.SAWMILL: SAWMILLS,
	Building.FISHING_HUT: FISHING_HUTS,
	Building.WAREHOUSE: {
		Faction.ENGLISH: preload("res://assets/models/building_warehouse_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_warehouse_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_warehouse_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_warehouse_pirate.glb"),
	},
	Building.SHIPYARD: {
		Faction.ENGLISH: preload("res://assets/models/building_shipyard_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_shipyard_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_shipyard_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_shipyard_pirate.glb"),
	},
	Building.TOWER: {
		Faction.ENGLISH: preload("res://assets/models/building_tower_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_tower_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_tower_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_tower_pirate.glb"),
	},
	Building.DISTILLERY: {
		Faction.ENGLISH: preload("res://assets/models/building_distillery_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_distillery_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_distillery_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_distillery_pirate.glb"),
	},
	Building.CLOTH_WORKSHOP: {
		Faction.ENGLISH: preload("res://assets/models/building_cloth_workshop_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_cloth_workshop_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_cloth_workshop_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_cloth_workshop_pirate.glb"),
	},
	Building.POWDER_MILL: {
		Faction.ENGLISH: preload("res://assets/models/building_powder_mill_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_powder_mill_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_powder_mill_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_powder_mill_pirate.glb"),
	},
	Building.FUR_HOUSE: {
		Faction.FRENCH: preload("res://assets/models/building_fur_house_french.glb"),
	},
	Building.MISSION: {
		Faction.SPANISH: preload("res://assets/models/building_mission_spanish.glb"),
	},
	Building.TAVERN: {
		Faction.PIRATE: preload("res://assets/models/building_tavern_pirate.glb"),
	},
	Building.ROYAL_ARSENAL: {
		Faction.FRENCH: preload("res://assets/models/building_royal_arsenal_french.glb"),
	},
	Building.MINT: {
		Faction.SPANISH: preload("res://assets/models/building_mint_spanish.glb"),
	},
	Building.WRECKERS_LIGHT: {
		Faction.PIRATE: preload("res://assets/models/building_wreckers_light_pirate.glb"),
	},
	Building.LIGHTHOUSE: {
		Faction.ENGLISH: preload("res://assets/models/building_lighthouse_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_lighthouse_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_lighthouse_spanish.glb"),
		# Un phare pris par des pirates devient le leur.
		Faction.PIRATE: preload("res://assets/models/building_wreckers_light_pirate.glb"),
	},
	Building.TRADING_POST: {
		Faction.ENGLISH: preload("res://assets/models/building_trading_post_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_trading_post_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_trading_post_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_trading_post_pirate.glb"),
	},
	# Celui du comptoir commercial, que les pirates ne bâtissent pas.
	Building.SMUGGLERS_POST: {
		Faction.PIRATE: preload("res://assets/models/building_trading_post_pirate.glb"),
	},
	Building.FORT: {
		Faction.ENGLISH: preload("res://assets/models/building_fort_english.glb"),
		Faction.FRENCH: preload("res://assets/models/building_fort_french.glb"),
		Faction.SPANISH: preload("res://assets/models/building_fort_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/building_fort_pirate.glb"),
	},
}
## Chantiers des mêmes bâtiments. `ConstructionStage` choisit les couches à montrer.
const BUILDING_SITES: Dictionary[int, Dictionary] = {
	Building.SAWMILL: SAWMILL_SITES,
	Building.FISHING_HUT: FISHING_HUT_SITES,
	Building.WAREHOUSE: {
		Faction.ENGLISH: preload("res://assets/models/site_warehouse_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_warehouse_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_warehouse_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_warehouse_pirate.glb"),
	},
	Building.SHIPYARD: {
		Faction.ENGLISH: preload("res://assets/models/site_shipyard_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_shipyard_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_shipyard_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_shipyard_pirate.glb"),
	},
	Building.TOWER: {
		Faction.ENGLISH: preload("res://assets/models/site_tower_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_tower_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_tower_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_tower_pirate.glb"),
	},
	Building.DISTILLERY: {
		Faction.ENGLISH: preload("res://assets/models/site_distillery_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_distillery_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_distillery_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_distillery_pirate.glb"),
	},
	Building.CLOTH_WORKSHOP: {
		Faction.ENGLISH: preload("res://assets/models/site_cloth_workshop_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_cloth_workshop_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_cloth_workshop_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_cloth_workshop_pirate.glb"),
	},
	Building.POWDER_MILL: {
		Faction.ENGLISH: preload("res://assets/models/site_powder_mill_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_powder_mill_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_powder_mill_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_powder_mill_pirate.glb"),
	},
	Building.TRADING_POST: {
		Faction.ENGLISH: preload("res://assets/models/site_trading_post_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_trading_post_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_trading_post_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_trading_post_pirate.glb"),
	},
	Building.FUR_HOUSE: {
		Faction.FRENCH: preload("res://assets/models/site_fur_house_french.glb"),
	},
	Building.MISSION: {
		Faction.SPANISH: preload("res://assets/models/site_mission_spanish.glb"),
	},
	Building.TAVERN: {
		Faction.PIRATE: preload("res://assets/models/site_tavern_pirate.glb"),
	},
	Building.ROYAL_ARSENAL: {
		Faction.FRENCH: preload("res://assets/models/site_royal_arsenal_french.glb"),
	},
	Building.MINT: {
		Faction.SPANISH: preload("res://assets/models/site_mint_spanish.glb"),
	},
	Building.SMUGGLERS_POST: {
		Faction.PIRATE: preload("res://assets/models/site_trading_post_pirate.glb"),
	},
	Building.WRECKERS_LIGHT: {
		Faction.PIRATE: preload("res://assets/models/site_wreckers_light_pirate.glb"),
	},
	Building.LIGHTHOUSE: {
		Faction.ENGLISH: preload("res://assets/models/site_lighthouse_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_lighthouse_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_lighthouse_spanish.glb"),
		# Un phare pris par des pirates devient le leur.
		Faction.PIRATE: preload("res://assets/models/site_wreckers_light_pirate.glb"),
	},
	Building.FORT: {
		Faction.ENGLISH: preload("res://assets/models/site_fort_english.glb"),
		Faction.FRENCH: preload("res://assets/models/site_fort_french.glb"),
		Faction.SPANISH: preload("res://assets/models/site_fort_spanish.glb"),
		Faction.PIRATE: preload("res://assets/models/site_fort_pirate.glb"),
	},
}
## La scierie bâtie, puis son chantier, par couches comme les bâtiments.
const SAWMILLS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/building_sawmill_english.glb"),
	Faction.FRENCH: preload("res://assets/models/building_sawmill_french.glb"),
	Faction.SPANISH: preload("res://assets/models/building_sawmill_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/building_sawmill_pirate.glb"),
}
## La même, sa cour rangée autrement : deux scieries ne se ressemblent pas toujours.
const PIT_SAWMILLS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/building_sawmill_english_2.glb"),
	Faction.FRENCH: preload("res://assets/models/building_sawmill_french_2.glb"),
	Faction.SPANISH: preload("res://assets/models/building_sawmill_spanish_2.glb"),
	Faction.PIRATE: preload("res://assets/models/building_sawmill_pirate_2.glb"),
}
const SAWMILL_SITES: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/site_sawmill_english.glb"),
	Faction.FRENCH: preload("res://assets/models/site_sawmill_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_sawmill_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_sawmill_pirate.glb"),
}
## De même pour la cabane de pêcheur.
const FISHING_HUTS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/building_fishing_hut_english.glb"),
	Faction.FRENCH: preload("res://assets/models/building_fishing_hut_french.glb"),
	Faction.SPANISH: preload("res://assets/models/building_fishing_hut_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/building_fishing_hut_pirate.glb"),
}
const FISHING_HUT_SITES: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/site_fishing_hut_english.glb"),
	Faction.FRENCH: preload("res://assets/models/site_fishing_hut_french.glb"),
	Faction.SPANISH: preload("res://assets/models/site_fishing_hut_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/site_fishing_hut_pirate.glb"),
}
## Ceux des champs et des chantiers, qui conduisent aussi les charrettes. Chez les Indigènes, des
## ouistitis, dessinés comme leur village.
const LABOURERS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/labourers_english.glb"),
	Faction.FRENCH: preload("res://assets/models/labourers_french.glb"),
	Faction.SPANISH: preload("res://assets/models/labourers_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/labourers_pirate.glb"),
	Faction.ISLANDER: preload("res://assets/models/islander_labourers.glb"),
}
## Trois dessins de marins par camp, un maillage chacun.
const SAILORS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/sailors_english.glb"),
	Faction.FRENCH: preload("res://assets/models/sailors_french.glb"),
	Faction.SPANISH: preload("res://assets/models/sailors_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/sailors_pirate.glb"),
	Faction.ISLANDER: preload("res://assets/models/islander_sailors.glb"),
}
## Figurants des bâtiments, un par métier.
const WORKERS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/workers_english.glb"),
	Faction.FRENCH: preload("res://assets/models/workers_french.glb"),
	Faction.SPANISH: preload("res://assets/models/workers_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/workers_pirate.glb"),
}
## Deux capitaines par camp : celui d'un navire ordinaire, puis celui du navire amiral.
const CAPTAINS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/captains_english.glb"),
	Faction.FRENCH: preload("res://assets/models/captains_french.glb"),
	Faction.SPANISH: preload("res://assets/models/captains_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/captains_pirate.glb"),
	Faction.ISLANDER: preload("res://assets/models/islander_captains.glb"),
}
## Groupes de six soldats, un maillage par soldat.
const SOLDIERS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/soldiers_english.glb"),
	Faction.FRENCH: preload("res://assets/models/soldiers_french.glb"),
	Faction.SPANISH: preload("res://assets/models/soldiers_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/soldiers_pirate.glb"),
}
## Unités spéciales, d'après leur arme : elle dit déjà leur camp.
const SPECIALISTS: Dictionary[int, PackedScene] = {
	SoldiersWeapon.CANNON: preload("res://assets/models/gunners.glb"),
	SoldiersWeapon.PIKE: preload("res://assets/models/pikemen.glb"),
	SoldiersWeapon.POWDER_BARREL: preload("res://assets/models/bombers.glb"),
}
const FIELD_CANNON: PackedScene = preload("res://assets/models/field_cannon.glb")
const POWDER_BARREL: PackedScene = preload("res://assets/models/powder_barrel.glb")
## Habitants des ports, un maillage par rôle.
const RESIDENTS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/residents_english.glb"),
	Faction.FRENCH: preload("res://assets/models/residents_french.glb"),
	Faction.SPANISH: preload("res://assets/models/residents_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/residents_pirate.glb"),
}
## Les mêmes pour la distillerie, l'atelier de toile et la poudrière.
const REFINERY_UPGRADES: Array = [
	preload("res://assets/models/upgrade_refinery_2.glb"),
	preload("res://assets/models/upgrade_refinery_3.glb"),
	preload("res://assets/models/upgrade_refinery_4.glb"),
	preload("res://assets/models/upgrade_refinery_5.glb"),
]
## Les mêmes pour les autres bâtiments uniques et le comptoir commercial.
const UNIQUE_UPGRADES: Array = [
	preload("res://assets/models/upgrade_landmark_2.glb"),
	preload("res://assets/models/upgrade_landmark_3.glb"),
	preload("res://assets/models/upgrade_landmark_4.glb"),
	preload("res://assets/models/upgrade_landmark_5.glb"),
]
## Les mêmes pour le Fort et la taverne.
const BARRACKS_UPGRADES: Array = [
	preload("res://assets/models/upgrade_barracks_2.glb"),
	preload("res://assets/models/upgrade_barracks_3.glb"),
	preload("res://assets/models/upgrade_barracks_4.glb"),
	preload("res://assets/models/upgrade_barracks_5.glb"),
]
const GRAND_FORTS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/grand_fort_english.glb"),
	Faction.FRENCH: preload("res://assets/models/grand_fort_french.glb"),
	Faction.SPANISH: preload("res://assets/models/grand_fort_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/grand_fort_pirate.glb"),
}
## Détails ajoutés au modèle, du niveau 2 au dernier. `Building.NONE` : le port. Une scierie
## change plutôt de logis (`FarmhouseModels`). Un modèle pour tous les camps, ou un par camp.
const UPGRADES: Dictionary[int, Array] = {
	Building.DISTILLERY: REFINERY_UPGRADES,
	Building.CLOTH_WORKSHOP: REFINERY_UPGRADES,
	Building.POWDER_MILL: REFINERY_UPGRADES,
	Building.FUR_HOUSE: UNIQUE_UPGRADES,
	Building.MISSION: UNIQUE_UPGRADES,
	Building.TAVERN: BARRACKS_UPGRADES,
	Building.TRADING_POST: UNIQUE_UPGRADES,
	Building.ROYAL_ARSENAL: UNIQUE_UPGRADES,
	Building.MINT: UNIQUE_UPGRADES,
	Building.WRECKERS_LIGHT: UNIQUE_UPGRADES,
	Building.SMUGGLERS_POST: UNIQUE_UPGRADES,
	Building.LIGHTHOUSE: UNIQUE_UPGRADES,
	Building.FISHING_HUT: [
		preload("res://assets/models/upgrade_fishing_hut_2.glb"),
		preload("res://assets/models/upgrade_fishing_hut_3.glb"),
		preload("res://assets/models/upgrade_fishing_hut_4.glb"),
		preload("res://assets/models/upgrade_fishing_hut_5.glb"),
	],
	Building.WAREHOUSE: [
		preload("res://assets/models/upgrade_warehouse_2.glb"),
		preload("res://assets/models/upgrade_warehouse_3.glb"),
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_warehouse_4_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_warehouse_4_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_warehouse_4_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_warehouse_4_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_warehouse_5_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_warehouse_5_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_warehouse_5_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_warehouse_5_pirate.glb"),
		},
	],
	Building.SHIPYARD: [
		preload("res://assets/models/upgrade_shipyard_2.glb"),
		preload("res://assets/models/upgrade_shipyard_3.glb"),
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_shipyard_4_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_shipyard_4_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_shipyard_4_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_shipyard_4_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_shipyard_5_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_shipyard_5_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_shipyard_5_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_shipyard_5_pirate.glb"),
		},
	],
	Building.TOWER: [
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_tower_2_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_tower_2_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_tower_2_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_tower_2_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_tower_3_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_tower_3_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_tower_3_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_tower_3_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_tower_4_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_tower_4_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_tower_4_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_tower_4_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_tower_5_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_tower_5_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_tower_5_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_tower_5_pirate.glb"),
		},
	],
	Building.FORT: [
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_fort_2_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_fort_2_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_fort_2_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_fort_2_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_fort_3_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_fort_3_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_fort_3_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_fort_3_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_fort_4_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_fort_4_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_fort_4_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_fort_4_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_fort_5_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_fort_5_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_fort_5_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_fort_5_pirate.glb"),
		},
	],
	Building.NONE: [
		preload("res://assets/models/upgrade_port_2.glb"),
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_port_3_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_port_3_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_port_3_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_port_3_pirate.glb"),
		},
		{
			Faction.ENGLISH: preload("res://assets/models/upgrade_port_4_english.glb"),
			Faction.FRENCH: preload("res://assets/models/upgrade_port_4_french.glb"),
			Faction.SPANISH: preload("res://assets/models/upgrade_port_4_spanish.glb"),
			Faction.PIRATE: preload("res://assets/models/upgrade_port_4_pirate.glb"),
		},
		preload("res://assets/models/upgrade_port_5.glb"),
	],
}
## Morceaux de l'enceinte d'un port devenu Fort, posés par `FortWalls`.
const FORT_WALLS: Dictionary[int, PackedScene] = {
	Faction.ENGLISH: preload("res://assets/models/fort_walls_english.glb"),
	Faction.FRENCH: preload("res://assets/models/fort_walls_french.glb"),
	Faction.SPANISH: preload("res://assets/models/fort_walls_spanish.glb"),
	Faction.PIRATE: preload("res://assets/models/fort_walls_pirate.glb"),
}
const PORT_SITE: PackedScene = preload("res://assets/models/port_site.glb")
## Tracé du pont d'un navire, lu par `ShipDeck`.
const DECK: StringName = &"deck"
## Partagés par les modèles, qui n'en contiennent que les noms. Les formes peintes
## gardent leur propre matériau.
const MATERIALS: Dictionary[String, Material] = {
	"atlas": preload("res://assets/models/atlas.tres"),
	"pinnace_rigging": preload("res://assets/models/pinnace_rigging.tres"),
	"galleon_rigging": preload("res://assets/models/galleon_rigging.tres"),
	"fort_english": preload("res://assets/models/fort_english.tres"),
	"fort_french": preload("res://assets/models/fort_french.tres"),
	"fort_spanish": preload("res://assets/models/fort_spanish.tres"),
	"goods": preload("res://assets/models/goods.tres"),
	"cloth": preload("res://assets/models/cloth.tres"),
	"foliage": preload("res://assets/models/foliage.tres"),
	"crops": preload("res://assets/models/crops.tres"),
}
## Personnages, tous modèles libres : chaque fichier a son image peinte, et son genre un shader
## qui fait bouger les membres.
const PEOPLE: Dictionary[String, Shader] = {
	"people": preload("res://assets/models/people.gdshader"),
	"sailors": preload("res://assets/models/sailors.gdshader"),
	"soldiers": preload("res://assets/models/soldiers.gdshader"),
}
## Attelages, peints de la même façon. Le vent ne les fait pas bouger.
const HARNESS: Dictionary[String, Shader] = {
	"mule": preload("res://game/carts/mule.gdshader"),
	"cart": preload("res://game/carts/cart.gdshader"),
}
const PAINT: StringName = &"paint"
## El pueblo, le port des Indigènes : un modèle d'un seul tenant, sans mur ni aile.
const PUEBLO: PackedScene = preload("res://assets/models/islander_pueblo.glb")
## Leurs bâtiments déjà dessinés. Les autres ont l'allure que donne `FactionLook`.
const VILLAGE: Dictionary[int, PackedScene] = {
	Building.WAREHOUSE: preload("res://assets/models/islander_storehouse.glb"),
	Building.FISHING_HUT: preload("res://assets/models/islander_fishing_village.glb"),
	Building.SAWMILL: preload("res://assets/models/islander_loggers_camp.glb"),
}
## Ce que chaque niveau, du 2 au 5, ajoute au village (`NONE`) et à son grenier.
const VILLAGE_LEVELS: Dictionary[int, Array] = {
	Building.NONE: [
		preload("res://assets/models/islander_pueblo_2.glb"),
		preload("res://assets/models/islander_pueblo_3.glb"),
		preload("res://assets/models/islander_pueblo_4.glb"),
		preload("res://assets/models/islander_pueblo_5.glb"),
	],
	Building.WAREHOUSE: [
		preload("res://assets/models/islander_storehouse_2.glb"),
		preload("res://assets/models/islander_storehouse_3.glb"),
		preload("res://assets/models/islander_storehouse_4.glb"),
		preload("res://assets/models/islander_storehouse_5.glb"),
	],
}
## Une hutte en chantier, la même pour tout ce qu'ils bâtissent.
const VILLAGE_SITE: PackedScene = preload("res://assets/models/islander_site.glb")
## Matières des modèles indigènes, peints sommet par sommet et entourés d'encre.
const TOON: Dictionary[String, Material] = {
	"toon": preload("res://assets/models/toon.tres"),
	"ink": preload("res://assets/models/toon_ink.tres"),
	"toon_limbs": preload("res://assets/models/toon_limbs.tres"),
	"ink_limbs": preload("res://assets/models/ink_limbs.tres"),
	"toon_sailors": preload("res://assets/models/toon_sailors.tres"),
	"ink_sailors": preload("res://assets/models/ink_sailors.tres"),
}


static func port_scene(faction: int) -> PackedScene:
	return PUEBLO if faction == Faction.ISLANDER else PORTS[faction]


static func building_scene(building: int, faction: int) -> PackedScene:
	if faction == Faction.ISLANDER and VILLAGE.has(building):
		return VILLAGE[building]
	return BUILDINGS[building][FactionLook.of(Building.style_of(building, faction))]


## La scierie bâtie à `place`. Seul l'endroit choisit sa cour : tous les joueurs voient la même.
static func sawmill_at(faction: int, place: Vector2) -> PackedScene:
	if faction == Faction.ISLANDER:
		return VILLAGE[Building.SAWMILL]
	return (PIT_SAWMILLS if posmod(hash(place.round()), 2) == 1 else SAWMILLS)[
		FactionLook.of(faction)
	]


static func building_site_scene(building: int, faction: int) -> PackedScene:
	if faction == Faction.ISLANDER and VILLAGE.has(building):
		return VILLAGE_SITE
	return BUILDING_SITES[building][FactionLook.of(faction)]


## Batteries hautes que la compétence « Grand fort » ajoute au Fort.
static func grand_fort_scene(faction: int) -> PackedScene:
	return GRAND_FORTS[FactionLook.of(faction)]


## Détail ajouté à ce bâtiment quand il atteint ce niveau.
static func upgrade_scene(building: int, level: int, faction: int) -> PackedScene:
	if faction == Faction.ISLANDER and VILLAGE_LEVELS.has(building):
		return VILLAGE_LEVELS[building][level - 2]
	var detail: Variant = UPGRADES[building][level - 2]
	return detail[FactionLook.of(faction)] if detail is Dictionary else detail


static func soldiers_scene(faction: int, weapon: int) -> PackedScene:
	return SPECIALISTS.get(weapon, SOLDIERS[FactionLook.of(faction)])


## `null` : le modèle garde son propre matériau.
static func material_of(mesh: Mesh) -> Material:
	var own: Material = mesh.surface_get_material(0)
	var shader: Shader = PEOPLE.get(own.resource_name, HARNESS.get(own.resource_name))
	if shader == null:
		return MATERIALS.get(own.resource_name)
	# Rangé avec le modèle : toutes les troupes d'un camp partagent le même matériau.
	if not own.has_meta(PAINT):
		var painted := ShaderMaterial.new()
		painted.shader = shader
		painted.set_shader_parameter(PAINT, (own as BaseMaterial3D).albedo_texture)
		own.set_meta(PAINT, painted)
	return own.get_meta(PAINT)


## Peint un marin ou un capitaine dessiné en série. Ceux des Indigènes ont deux matières, la
## peinture puis le trait : elles vont sur le maillage, que toute la série partage.
static func dress_crew(crew: MultiMeshInstance3D) -> void:
	var mesh: Mesh = crew.multimesh.mesh
	if not TOON.has(mesh.surface_get_material(0).resource_name):
		crew.material_override = material_of(mesh)
		return
	crew.material_override = null
	for surface: int in mesh.get_surface_count():
		mesh.surface_set_material(surface, TOON[mesh.surface_get_material(surface).resource_name])


## Le même maillage porte sa peinture et son trait : une matière par surface.
static func _paint_toon(part: MeshInstance3D) -> void:
	for surface: int in part.mesh.get_surface_count():
		part.set_surface_override_material(
			surface, TOON[part.mesh.surface_get_material(surface).resource_name]
		)


static func create(scene: PackedScene) -> Node3D:
	var model: Node3D = scene.instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		if part.name == DECK:
			# Le tracé du pont se lit, il ne se dessine pas.
			model.set_meta(DECK, part.mesh)
			part.free()
			continue
		if TOON.has(part.mesh.surface_get_material(0).resource_name):
			_paint_toon(part)
			continue
		part.material_override = material_of(part.mesh)
	return model
