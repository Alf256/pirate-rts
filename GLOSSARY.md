# Glossaire

Documents en français, code en anglais. Un concept a un seul nom dans le code : celui de ce tableau. Un nouveau concept s'ajoute ici dans la même PR que son code.

Le jeu vouvoie le joueur : « Choisissez un navire », « votre port ». Un bouton reste à l'infinitif : « Bâtir ». `formal_address_test.gd` le vérifie.

| Français | Code | Définition |
| --- | --- | --- |
| Partie | `Match` | Une session de jeu, du départ à la victoire |
| Joueur | `Player` | Un participant ; contrôle une seule civilisation |
| Civilisation | `Faction` | `ENGLISH`, `FRENCH`, `SPANISH`, `PIRATE`, `ISLANDER` (Indigènes) |
| El pueblo | `FactionModels.PUEBLO`, `Building.VILLAGE` | Le port des Indigènes, et ce qu'il sait bâtir |
| Bonheur | `Happiness`, `Goods.HAPPINESS`, `HappinessSystem` | Ce que les Indigènes gagnent en vivant bien, et dépensent comme une ressource |
| Camp des cueilleurs | `Deposit.VILLAGE_CAMPS` | Exploitation de nourriture des Indigènes : une treille et un carré de fruits, sans arbres. Ses règles sont celles d'un champ |
| Camp de dressage | `Deposit.is_training_camp`, `Port.trains_marmosets`, `Troop.is_camp_in` | Ce que les Indigènes bâtissent sur un gisement de gibier : il ajoute des ouistitis à la troupe |
| Troupe de ouistitis | `Troop`, `TroopSystem`, `TroopCount` | Les ouistitis d'un joueur indigène, pour tous ses villages. Ceux qu'il attribue à une exploitation (`FarmCart.hands`) y travaillent ; les autres, libres (`Troop.idle`), vont aux chantiers (`Worksite.pace`) |
| Village de pêche | `Building.FISHING_HUT` | Cabane de pêcheur des Indigènes |
| Pirogue | `ShipType.PIROGUE`, `Ship.is_pirogue` | Navire des Indigènes, sans canon ni classe : la grande pirogue, leur navire amiral, et la pirogue à balancier, leur petit navire |
| Guerrier perroquet | `SoldiersWeapon.WAR_CLUB`, `LoneSoldier` | Unité d'un seul homme que recrute tout village des Indigènes (`Barracks.is_village_of`) |
| Dresseur de ouistitis | `SoldiersWeapon.MARMOSETS`, `Soldiers.marmosets`, `Soldiers.loot` | Unité d'un seul homme qui ne se bat pas ; ses ouistitis volent les ports ennemis de sa terre |
| Ouistiti | `Marmoset`, `MarmosetSystem` | Parti voler, loin de son dresseur ; un tir le fait fuir (`scare`). Ceux du village sont comptés par `Troop` |
| Fête | `FeastSystem`, `Port.feast_time_left`, `Feast` | Donnée par un village contre du bonheur, elle rapporte des points de victoire à sa fin |
| Pirogue de pêche | `ShipModels.Look.FISHING_CANOE` | Barque de pêche des Indigènes |
| Allure d'emprunt | `FactionLook` | Camp dont un autre prend les modèles tant qu'il n'a pas les siens |
| Carte | `SeaMap` | Géographie fixe de la partie : limites, îles, gisements, emplacements et départs |
| Île | `Island` | Terre que les navires contournent ; les côtes du continent en font partie |
| Carte des côtes | `ShoreMap` | Distance à la côte lue par l'affichage de la mer ; sans effet sur les règles |
| Sillage | `Wake` | Écume autour et derrière un navire ; sans effet sur les règles |
| Trace, sillage qu'on peut suivre | `WakeTrail` | Morceau de sillage qui reste sur l'eau, vu seulement à portée de vue |
| Navigation | `Navigation` | Dit où un navire peut aller et par quel chemin |
| Marchand | `Merchant` | Toute civilisation sauf les pirates |
| Navire | `Ship` | L'unique unité ; transporte, escorte et combat |
| Type de navire | `ShipType` | Frégate (`FRIGATE`), galion (`GALLEON`) ou brigantin (`BRIG`) : un par faction, gardé après une capture |
| Classe | `ShipClass` | Petit navire (`SMALL`) : goélette, chébec ou patache ; puis frégate, galion, vaisseau de ligne (`SHIP_OF_THE_LINE`) ou baleinier (`WHALER`), choisi une fois pour toutes. Le navire amiral n'en a pas (`NONE`) |
| Apparence d'un navire | `ShipModels.Look` | Modèle qui montre un navire : celui de son type pour un navire amiral, sinon celui de sa classe. L'aviso (`AVISO`) attend que les Anglais soient jouables |
| Statistiques d'un navire | `ShipStats` | Ce qui distingue un type, en facteurs des valeurs communes de `Balance` |
| Cale | `hold` | Cargaisons à bord d'un navire ; une place, une de plus pour un galion et avec une grande cale. Une place contient 1 cargaison, ou 4 de bois, de pierre ou de nourriture (`units_per_hold`) |
| Échange | `ExchangeSystem`, `ExchangePanel` | Ce qu'un navire à quai (`DOCK`) emporte (`TAKE`) ou dépose (`DROP`) dans un port de son joueur |
| Module | `ShipModule` | Équipement d'un navire, un à chacun de ses deux premiers niveaux : grande cale (`LARGE_HOLD`), voiles renforcées (`REINFORCED_SAILS`), grappins (`GRAPNELS`), coque doublée (`DOUBLED_HULL`) ou grand gouvernail (`LARGE_RUDDER`) |
| Amélioration | `ShipUpgrade` | Bonus gratuit qu'un navire choisit à chaque niveau, en plus de ses modules. Baleinier : Grande cale (`HOLD`), À contre-vent (`WINDWARD`), Tuer Willy (`HARPOON`). Autres navires : Tir rapide (`RAPID_FIRE`), Poudre généreuse (`GENEROUS_POWDER`), Balistique (`BALLISTICS`) |
| Nom d'un navire | `ship_name` | Donné à la création, modifiable par le propriétaire |
| Colonie | `Port` | Un port et tout ce qui en dépend : stock, bâtiments, exploitations |
| Nom d'une colonie | `port_name`, `PortNames`, `PortNameEditor`, `ColonyNaming` | Donné à la fondation ; une fenêtre propose alors de le changer, et le menu du port le permet ensuite |
| Flotte | `Fleet` | Tous les navires d'un joueur, y compris ceux en Europe |
| Sélection | `Selection`, `SoldiersSelection` | Unités du joueur qui recevront le prochain ordre : navires et soldats ensemble |
| Arc d'un flanc, angle mort | `broadside_arc`, `Balance.flank_covers`, `FlankArcs` | Ce que les canons d'un bord peuvent viser ; le reste, devant la proue et derrière la poupe, est un angle mort |
| Coque | `Hull` | Points de vie d'un navire |
| Ouvriers | `LabourersNode` | Équipe de 4 figurants, dans les exploitations et sur les chantiers ; un décor, que personne ne commande |
| Habitants | `TownLife` | Personnages qui animent un port et ses bâtiments ; un décor |
| Appontement | `jetty` | Petit ponton de planches au niveau du quai, ajouté par un niveau du port ; un décor |
| Chaland | `lighter` | Barque à fond plat amarrée au quai d'un port, que des porteurs déchargent ; un décor |
| Tournée | `TownLife.Rounder` | Habitant qui travaille à un poste puis marche au suivant (`round_<rôle>`) |
| Poules | `HenFlock` | Volaille d'une cour, libre dans son terrain (`pen_hen`) ; un décor |
| Ferme | `Deposit.title`, `FarmhouseModels.FRENCH_FARMS` | Le champ de nourriture des Français : mêmes règles que « Champ », avec un autre nom et ses propres modèles |
| Moulin à vent | `FarmExtension.MILL`, `Port.mill_level`, `FarmYard.mill_place`, `YardExtensionNode` | Extension d'un champ de nourriture, qui accélère sa production ; le joueur le pose dans le domaine de la ferme. Rien à voir avec la poudrière (`POWDER_MILL`) |
| Boulangerie | `FarmExtension.BAKERY`, `Port.bakery_level`, `FarmYard.bakery_place`, `YardExtensionNode` | Extension d'un champ de nourriture français : chantiers plus rapides et soldats moins chers dans la colonie |
| Champ de blé | `FarmYard.wheat_place`, `WheatFieldNode` | Second champ, qui vient avec le moulin et se moissonne comme le premier ; un décor |
| Soldats épargnés | `Port.soldier_savings`, `Barracks.special_price` | Centièmes de cargaison qu'une boulangerie a fait gagner sur les recrues, en attendant d'en faire une entière |
| Figurant | `TownLife.Stander` | Habitant qui tient un poste devant un bâtiment (`stand_<rôle>`) et y répète un geste (`TownLife.Task`) |
| Soldats | `Soldiers` | Unité terrestre, ordinaire (mousquetaires, conquistadors, boucaniers) ou spéciale |
| Survol d'une unité | `SoldiersHover`, `SeaHover` | Ce que l'on sait des soldats, du navire ou de la baleine sous le pointeur (`PointerHover`) |
| Unité spéciale | `SoldiersWeapon.is_special` | Canonniers (`CANNON`), piquiers (`PIKE`) ou artificiers (`POWDER_BARREL`) : leur arme les définit et ne change pas |
| Déserteurs | `DesertersSystem`, `Soldiers.faction` | Unité spéciale européenne qui rejoint un pirate et garde sa tenue |
| Baril de poudre | `PowderBarrel` | Posé par des artificiers contre un bâtiment ; il explose, ou un défenseur l'éteint (`snuffed`) |
| Caserne | `Barracks` | Bâtiment où un camp recrute, arme et complète ses soldats : le Fort (`FORT`) pour les Français et les Espagnols, la taverne (`TAVERN`) pour les pirates. Le joueur lit « lieu de recrutement » |
| Fort | `FORT` | Le port transformé, pour tous les camps : des murs, des canons (`fort_cannons`) et, sauf chez les pirates, la caserne |
| Arme | `SoldiersWeapon`, `WeaponSystem` | Ce que porte une unité de soldats, deux au choix par camp : mousquet ou grenades, arquebuse ou épée, long fusil ou sabre. Elle en change (`equip`) gratuitement près d'une caserne |
| Embarquer, débarquer | `embark`, `land` | Passage de soldats d'une plage à un navire (`ship_id`), et retour (`landing_beach`) |
| Combat terrestre | `LandCombatSystem` | Tirs des soldats sur des soldats, des charrettes, un bâtiment ou un navire près du rivage |
| Ennemi à portée | `Foe` | Ce que des soldats peuvent viser : unité, charrette, bâtiment ou navire |
| Ligne de tir | `LineOfFire` | Dit si un tir à terre passe ; montagnes, ports et bâtiments l'arrêtent |
| Renforts | `refill` | Soldats qui rejoignent une unité près d'un port, contre de la nourriture |
| Fuir, à l'abri | `is_fleeing`, `shelter_time` | Charrette attaquée, qui rentre puis attend la fin du danger |
| Alerte | `ALERT`, `AttackAlert` | Prévient un joueur attaqué à terre hors de son écran |
| Solidité | `building_solidity`, `building_damage` | Ce qu'un bâtiment supporte, et ce qu'il en a perdu ; un navire a une coque |
| Réparation d'un bâtiment | `BuildingRepairSystem` | Chantier d'un port sur un bâtiment abîmé, contre du bois |
| Prise d'un port | `PortCaptureSystem`, `capturer_id` | Des soldats tiennent à côté d'un port ennemi, qui change de camp ; un navire, lui, s'aborde |
| Chemins à terre | `LandNavigation` | Dit où des soldats peuvent marcher et par quel chemin |
| Abattage | `Woodcutting` | Coupe des arbres par une scierie, qui en tire du bois, ou à la place d'un chantier |
| Place d'un bâtiment | `BuildingGround` | Lieu choisi par le joueur près d'un port ; ses arbres tombent au début du chantier |
| Extension du port | `PortExtension` | Bâtiment qui agrandit le port au lieu de se poser en ville : entrepôt et chantier naval le long du rivage, Fort autour du port |
| Aile du port | `PortWing`, `WingModel` | Ce qu'une extension ajoute au port : un quai (`quay`) et un deuxième rang vers les terres (`yard`), faits de tronçons |
| Plan du port | `PortPlan`, `SeaMap.port_plan` | Place de chaque aile et des murs du Fort, propre à chaque port et déduite de la carte |
| Place gardée | `PortPlan.reserve`, `PortOutline` | Tout ce que l'entrepôt, le chantier naval et l'enceinte du Fort occuperont, bâtis ou non : ni route, ni bâtiment, ni clôture |
| Rivage | `Waterfront` | Ligne douce qui suit la côte des deux côtés d'un port ; ses ailes la longent |
| Cale du port | `Slipway` | Là où un port construit son navire : sur la rampe du chantier naval (`slipways.js`, `launchways.js`), sinon à côté du port |
| Mise à l'eau | `Launching`, `LaunchSystem` | Trajet d'un navire neuf, de sa cale à la mer. Intouchable et sans ordres jusqu'au bout |
| Cran de rotation | `building_turn`, `building_turns`, `Building.TURNS` | Rotation d'un bâtiment par le joueur, en 24 crans de 15 degrés ; 0 garde l'orientation de départ |
| Bâtiment | `Building` | Entrepôt (`WAREHOUSE`), chantier naval (`SHIPYARD`), tour (`TOWER`), distillerie (`DISTILLERY`), atelier de toile (`CLOTH_WORKSHOP`), poudrière (`POWDER_MILL`), scierie (`SAWMILL`), cabane de pêcheur (`FISHING_HUT`), comptoir commercial (`TRADING_POST`), Fort (`FORT`) ou taverne (`TAVERN`), ajouté à un port par ses charrettes et ses ouvriers |
| Bâtiment unique | `UniqueBuilding` | Bâtiment qu'un camp est seul à construire : maison des fourrures (`FUR_HOUSE`) et arsenal royal (`ROYAL_ARSENAL`) français, mission (`MISSION`) et hôtel des monnaies (`MINT`) espagnols, phare des naufrageurs (`WRECKERS_LIGHT`) pirate |
| Valeur de l'or | `gold_worth` | Ressources manquantes que remplace 1 or dans un prix, dans la colonie de l'hôtel des monnaies |
| Prix versé | `Cost.settled` | Ce qu'un port donne vraiment pour un prix, l'or remplaçant ce qui manque |
| Changer un module | `ShipModule.swaps` | Remplacer un module déjà posé par l'autre choix du même niveau, dans un arsenal royal |
| Phare | `LIGHTHOUSE`, `Lighthouse` | Bâtiment qui voit très loin, contre de l'huile la nuit. Les pirates ont celui des naufrageurs |
| Interrupteur du phare | `LightSystem.TURN_ON`, `TURN_OFF`, `Port.is_light_turned_off` | Ce que choisit son propriétaire. Éteint faute d'huile ou par lui, le phare est `is_light_out` |
| Huile du phare | `LightSystem` | Ce que brûle un phare allumé : 1 huile par nuit |
| Feu du phare | `Beacon` | Flammes et éclat d'un phare, et cercle de celui des naufrageurs |
| Canon d'un port | `PortGun` | Canon visible de la petite tour, du Fort ou de la Tour : sa place et l'arc où il tire (`PortCannon` : son modèle ; `GunArcs` : les arcs au sol ; `TowerArcs` : ceux d'une Tour dont le menu est ouvert) |
| Canonnier d'un port | `Gunner` | Soldat de décor à la culasse d'un canon de port. À distinguer des canonniers, l'unité spéciale |
| Faisceau | `LightBeam` | Lumière qui tourne autour d'un phare de pierre, la nuit |
| Lueur | `LightDisplay` | Lumière allumée que tous voient de loin la nuit |
| Comptoir commercial | `TRADING_POST`, `TradingPostSystem` | Bâtiment des Français et des Espagnols qui reçoit les commandes de la métropole |
| Commande de la métropole | `Commission` | Cargaisons que l'Europe demande au comptoir d'une colonie, à elle seule, contre de l'or : proposée (`OFFERED`), acceptée, puis livrée (`DELIVERED`) ou perdue (`LOST`). À ne pas confondre avec un ordre (`Order`) |
| Parchemin de commande | `CommissionStrips` | Ligne en haut à droite pour chaque commande de la métropole qui attend une réponse |
| Navire marchand | `Ship.is_trader` | Navire envoyé par la métropole pour une commande, que personne ne commande. Un navire d'un joueur marchand n'en est pas un |
| Comptoir pirate | `SMUGGLERS_POST`, `SmugglerSystem` | Bâtiment débloqué par la Contrebande (`Building.UNLOCKED`), où les pirates vendent leurs cargaisons volées |
| Contrebandier | `Ship.is_smuggler` | Navire marchand qui vient commercer avec un comptoir pirate |
| Navire de commerce | `CompanySystem`, `Ship.is_company` | Navire marchand qui vient seul vendre le trop-plein d'un port (`surplus`), avec la compétence du même nom |
| Flotte des Indes | `TreasureFleetSystem`, `Ship.is_treasure` | Galion et frégates qui exportent seuls l'or d'un port plein, avec la compétence du même nom |
| Relique | `Relic`, `RelicSystem` | Objet caché sur une île, connu d'un seul joueur, que ses soldats portent à une mission contre de l'or |
| Oratoire | `RelicDisplay` | Ruine où attend une relique |
| Casemates | `Balance.casemates_range` | Abris du Fort : les soldats proches perdent moins d'hommes, avec la compétence du même nom |
| Grand fort | `Port.has_grand_fort`, `FactionModels.GRAND_FORTS` | Fort agrandi de deux batteries hautes par la compétence du même nom |
| Équipage | `ShipCrew` | Marins visibles à bord. Du décor : ils ne se comptent pas et ne changent aucune règle |
| Capitaine | `ShipCaptain` | Celui qui tient la barre d'un navire. Du décor, comme l'équipage |
| Pont | `ShipDeck` | Points d'un navire où ses marins marchent, et leurs postes |
| Service | `ShipCrew.Duty` | Ce qui occupe tout l'équipage : mer, repos, tempête ou combat |
| Équipage reposé | `crew_rest` | Navire réparé dans un port qui a une taverne : il aborde plus vite jusqu'à sa prochaine prise |
| Route | `Port.roads`, `RoadSystem`, `RoadGround` | Chemin de la porte du dépôt (entrepôt ou port) à celle d'un bâtiment ou d'une exploitation |
| Disposition | `DepositLayouts`, `FactionModels.sawmill_at` | Façon dont une exploitation est rangée ; un décor, que la carte seule choisit, donc le même pour tous |
| Porte | `Doorway` | Où s'arrête la route d'un bâtiment, d'un port ou d'une exploitation, et la direction par laquelle on en sort (`outward`) |
| Ouverture | `FarmGate`, `SeaMap.gate_turn` | Passage dans la clôture d'un champ, d'une plantation ou d'un camp de trappeurs, tourné vers la ville ; la route s'arrête devant |
| Cour | `FarmYard`, `SeaMap.farm_yard` | Place de la maison d'une exploitation, dans la même clôture que l'ouvrage ; gardée libre dès le début |
| Équipe d'un champ | `FieldCrew`, `LabourersNode.show_hands` | Ouvriers qui parcourent ses rangs ; chaque niveau en ajoute un ; un décor |
| Trappeurs | `TrapperCamp`, `Trapper` | Les quatre figurants d'un camp de trappeurs, leurs postes et leurs chemins ; un décor |
| Chasse | `Hunt` | Deux trappeurs vont tirer, dépecer et rapporter l'animal d'une cargaison ; un décor, à ne pas confondre avec `Hunting`, la règle |
| Proie | `Prey` | L'animal que des trappeurs chassent, puis sa dépouille |
| Peau roulée | `HideRoll` | La peau que l'un des deux rapporte sous le bras |
| Récolte visible | `CropHarvest` | Trajet des ouvriers qui coupent les plantes rang par rang, et plantes qui repoussent (`reaped`) ; un décor |
| Saison d'un champ | `CropCycle` | De la terre nue à la récolte : pousse (`growth`), dorure (`gold`) et part récoltée (`reaped`) ; suit la cargaison du joueur, ou sa propre horloge chez les autres ; un décor |
| Plants d'un champ | `FieldPlants` | Maïs, blé et gerbes d'un champ de nourriture, qui poussent et bougent au vent |
| Travail d'un champ | `FieldWork`, `FieldHand` | Où travaillent les ouvriers d'un champ de nourriture, et la tâche de chacun : deux récoltent, les autres vivent dans la ferme |
| Réseau de routes | `RoadNetwork`, `RoadMesh` | Les routes d'un port réunies en une seule chaussée : tronçons (`branches`), croisements et petites places (`squares`) |
| Bord de route | `Roadside` | Bordure (`kerb`), galets (`pebble`), planches (`plank`), bornes (`borne`) et lanternes (`lamp`) d'une chaussée |
| Porteurs | `Porters` | Ceux qui mènent la charrette d'un bâtiment qui consomme des ressources, et apportent le chargement (`cargo`) d'une recette, d'un navire ou d'une recrue |
| Charrette | `Cart`, `CartNode` | Attelage d'une mule et de son conducteur, qui transporte une ressource à la fois sur les routes |
| Sentier, porteur indigène | `Trailside`, `Carrier`, `MarmosetCarrier` | Route d'un village indigène, et le ouistiti qui y transporte une ressource à la place d'une charrette. `Carrier` est ce que l'affichage déplace, charrette ou ouistiti |
| Niveaux du village, chantier indigène | `FactionModels.VILLAGE_LEVELS`, `FactionModels.VILLAGE_SITE`, `Balance.upgrade_price` | Ce que chaque niveau ajoute à El pueblo et à son grenier, la hutte en construction, et le prix d'un niveau pour un camp, en bonheur pour les deux derniers |
| Charrette d'exploitation | `FarmCart` | Charrette qui porte au dépôt les cargaisons d'une exploitation : elle en prend une dans la réserve (`LOAD`), va au dépôt (`OUT`) et revient (`BACK`) ; la nuit, elle rentre au dépôt (`REST`) et y dort (`is_resting`) |
| Bûcherons | `WoodcutterCrew`, `WoodcutterDisplay` | Les quatre figurants d'une scierie, chacun à un arbre qu'elle abat (`PlayerView.fellings`) ; un décor, que personne ne commande |
| Ébranchage | `Limbing`, `LimbedTree`, `TreeParts` | Ce qu'un bûcheron fait de l'arbre tombé : ses branches enlevées par paquets, puis son tronc coupé en billes ; un décor |
| Bille | `Billet` | Morceau de tronc qu'un bûcheron rapporte sur l'épaule |
| Scierie | `Building.SAWMILL`, `Sawmill` | Exploitation du bois, posée où le joueur veut près des arbres ; `ExploitationSystem` la fait travailler |
| Cabane de pêcheur | `Building.FISHING_HUT` | Exploitation du rivage, qui rapporte de la nourriture sans gisement ; bâtie au bord de l'eau (`Building.is_coastal`), elle regarde le large. `Building.HARVESTS` dit ce que rapporte un bâtiment qui est une exploitation |
| Barque de pêche | `ShipClass.FISHING_BOAT`, `Port.boat_id` | Petit bateau d'une cabane de niveau 3, que son joueur mène aux bancs de poissons (`FishingSystem`) ; elle n'est pas de la flotte. Celle des Pirates est une pirogue (`PIRAGUA`) |
| Banc de poissons | `FishShoal` | Poissons du rivage qu'une barque suit (`Ship.shoal_id`), en surface ou au fond ; `Shoal` est son dessin. À ne pas confondre avec un banc de baleines, `WhalePod` |
| Filet | `net_place`, `net_progress` | Ce que la barque lance (`CAST`) sur le banc qu'elle suit ; sa chance dépend de la distance |
| Maison | `Farmhouse`, `Building.HOUSE` | Celle d'une exploitation, bâtie avec elle ; son niveau est celui de l'exploitation (`Port.opened_levels`), de la cabane au manoir agricole. Ce n'est pas un bâtiment du port |
| Bois gardé | `Sawmill.kept_wood` | Prix de la première scierie, que la plus ancienne colonie garde, et qu'aucune autre dépense ne peut prendre |
| Raffinage | `RefiningSystem` | Fabrication de rhum, de toile ou de poudre noire par un bâtiment, avec le stock de son port ; la recette (`recipe`) dit ce qu'il faut |
| Amélioration d'un bâtiment | `UpgradeSystem` | Passage d'un bâtiment, ou du port, au niveau suivant (`building_levels`, `Port.level`) contre des ressources |
| Chantier, travaux | `Worksite`, `WorksiteSystem` | Bâtiment, exploitation, amélioration ou réparation en cours (`Kind`) ; il a un prix (`price`), ce qui est arrivé (`brought`) et le travail fait (`work_done`). À ne pas confondre avec le chantier naval (`SHIPYARD`) |
| Extension d'une exploitation | `FarmExtension`, `FarmExtensionSystem`, `Worksite.Kind.EXTENSION` | Réserve, moulin, scie à eau, pépinière, indigoterie, école des mousses, charpenterie fine ou coureurs des bois, ajouté à une exploitation bâtie puis amélioré jusqu'au niveau 5. Rien à voir avec une extension du port (`PortExtension`) |
| Place d'une extension | `ExtensionSpot`, `Port.extension_spots`, `ExtensionGround`, `ExtensionPlacement`, `Balance.extension_reach` | Où le joueur a posé une extension d'exploitation, et ses crans de rotation |
| Chemin de terre | `FarmTrails`, `TrailNetwork` | Sentier d'un domaine, de la porte de sa maison à celle de chaque extension, et entre ses champs |
| Domaine | `FarmDomain`, `FarmFence` | L'ouvrage, sa maison et les extensions posées autour, dans une seule clôture |
| Scie à eau | `FarmExtension.WATER_SAW`, `Port.building_saws` | Extension d'une scierie, qui accélère sa production |
| Domaine de la scierie | `SawmillYard` | Sa cour close, avec la place de la scie à eau et de la pépinière de chaque côté |
| Charpenterie fine | `FarmExtension.CARPENTRY`, `Port.building_carpentries`, `Port.carpentry_level`, `Port.solidity_of`, `Balance.carpentry_bonus` | Extension de la scierie française : tous les bâtiments de la colonie encaissent plus de dégâts |
| Coureurs des bois | `FarmExtension.RUNNERS`, `Port.runners_level`, `Port.night_share`, `Balance.runners_night_share` | Extension française du camp de trappeurs : le camp travaille la nuit, plus ou moins vite |
| Guérite | `WatchtowerSystem`, `Balance.watchtower_level` | Au poste des coureurs des bois, dès le niveau 4 : un guetteur tire sur les soldats ennemis à terre. Rien à voir avec la Tour (`Building.TOWER`) |
| École des mousses | `FarmExtension.SCHOOL`, `Port.building_schools`, `Port.school_level`, `Balance.school_experience` | Extension de la cabane de pêcheur française : les navires lancés par la colonie commencent avec de l'expérience. Se débloque par la compétence du même nom (`FarmExtension.UNLOCKED`) |
| Convoi | `MerchantConvoy` | Deux navires chargés d'un joueur assez proches pour aller plus vite, avec la compétence « Convois ». À ne pas confondre avec les navires sans joueur de `ConvoySystem` |
| Crédit | `Credit`, `Worksite.owed` | Chantier lancé avec une part de son prix : le port paie le reste quand il l'a |
| Ligne de bataille | `BattleLine` | Trois navires armés d'un joueur assez proches pour recharger plus vite, avec la compétence du même nom |
| Charpentiers du bord | `ShipCarpentersSystem` | Réparation d'un navire loin de tout combat, avec la compétence du même nom |
| Navire perdu | `LastStandSystem`, `Ship.last_stand` | Navire à la coque vide qui tire encore quelques secondes avant de couler |
| Pépinière | `FarmExtension.NURSERY`, `Port.building_nurseries`, `Balance.nursery_speed` | Extension d'une scierie : les arbres repoussent plus vite autour d'elle |
| Indigoterie | `FarmExtension.INDIGO_WORKS`, `Port.indigo_level`, `YardExtensionNode` | Extension de la carrière des Français, qui donne de l'indigo ; elle tient dans la cour la place qu'un champ garde à son moulin |
| Indigo | `Goods.INDIGO` | Teinture bleue, la seule ressource que seuls les Français savent faire ; un voleur en tire deux fois plus de points |
| Réserve, grenier | `FarmExtension.RESERVE`, `Port.reserve_levels`, `Port.building_reserves`, `FarmCart.stored`, `ReserveModels` | Extension qui garde les cargaisons prêtes d'une exploitation, en attendant sa charrette ; le grenier du champ ou l'abri des autres |
| Charrette de chantier | `SiteCart` | Charrette d'un port qui porte une ressource à l'un de ses chantiers, puis revient à vide |
| Ouvriers | `WorksiteDisplay` | Personnages au marteau devant un chantier ; un décor, pas une unité du joueur |
| Port | `Port` | Stocke, construit, répare et tire |
| Emplacement de port | `PortSite` | Lieu prévu sur la carte pour fonder un port |
| Faune | `Wildlife` | Troupeaux des gisements de gibier, dont le nombre suit la partie, mouettes, aras, baleines et dauphins, qui sont du décor |
| Volée d'aras | `Parrots` | Deux à six aras qui se posent ensemble dans les arbres et s'envolent quand on les dérange. Décor |
| Ara apprivoisé | `Mascot` | Perroquet du navire amiral et de la taverne des pirates. Décor |
| Cargaison | `Cargo` | Une unité de ressource, au port ou à bord |
| Ressource | `Goods` | Donnée par les îles (`NATURAL`) : `WOOD` (bois), `FOOD` (nourriture), `STONE` (pierre), `GOLD` (or), `FURS` (fourrures), `SPICES` (épices) ; ou fabriquée au port : `RUM` (rhum), `CLOTH` (toile), `GUNPOWDER` (poudre noire) ; ou tirée des baleines : `WHALE_OIL` (huile de baleine). `EXPORTED` : celles que l'Europe achète |
| Plaine | `Plain` | Terrain plat d'une île, couvert d'arbres et assez grand pour de futures armées |
| Montagne | `Relief` | Hauteur d'une île, à l'écart des ports et des plaines. On ne bâtit pas sur une pente, et les soldats contournent les falaises et les parois |
| Relief | `Relief` | Hauteur du sol d'une île, pour les règles. L'affichage y ajoute les sols aplatis |
| Terre remuée | `ShapedGround`, `GroundSystem` | Ce que la bataille a creusé ou entassé, en plus du relief d'origine ; un joueur ne connaît que ce qu'il a vu |
| Pilonnage | `BombardSystem` | Tir d'un navire sur un point de la terre |
| Tranchée | `TrenchSystem` | Creux qu'une unité de soldats creuse sur place dans la terre remuée |
| Couvert | `Soldiers.cover` | Part du corps que cache le creux où se tient une unité |
| Sol aplati | `LevelledGround`, `IslandGround` | Terrain mis à plat sous un bâtiment, pour l'affichage seulement |
| Repousse | `Regrowth` | Retour d'un arbre abattu, en trois stades : pousse (`SAPLING`), jeune arbre (`YOUNG`), arbre (`TREE`) |
| Baleine | `Whale` | Animal du large qu'un baleinier traque, puis chasse (`WhalingSystem`). Elle est à celui dont les baleinières rament vers elle (`hunter_id`) jusqu'à être prise ou s'échapper. Échappée, elle disparaît un moment (`whales_away`) et gagne de l'expérience (`escapes`, `level`). Un autre navire peut la blesser au canon (`wounds`) et la couler (`KILLED`), sans rien y gagner |
| Baleine dangereuse | `WhaleRamSystem` | Baleine de niveau 4 ou 5 : elle heurte (`RAMMED`) les navires qui passent trop près |
| Race de baleine | `WhaleBreed` | Baleine à bosse (`HUMPBACK`), baleine bleue (`BLUE`) ou cachalot (`SPERM`) : ce qu'elle donne en dépend. `WhaleLook` dit ce qui les distingue à l'écran |
| Banc | `WhalePod` | Baleines d'une même race qui vivent autour d'un même endroit. `Pod`, dans le décor, est un groupe de dauphins |
| Baleinière | `Whaleboat` | Chaloupe de chasse d'un baleinier, avec ses rameurs et son harponneur. Le joueur les lâche (`LAUNCH`) à la bonne distance ; une baleinière qui chavire est repêchée (`boats_adrift`), puis réparée avec du bois (`broken_boats`) |
| Carcasse | `Carcass` | Baleine prise, amarrée le long du baleinier pendant qu'on la dépèce |
| Dépeçage | `Flensing` | Travail du baleinier sur sa carcasse (`FlensingSystem`) : il ne bouge pas, et les cargaisons montent une par une. Le joueur peut couper les amarres (`CUT`) |
| Contrebande | `ExchangeSystem.is_smuggled` | Vente immédiate de l'huile de baleine déposée dans un port pirate |
| Gibier | `Hunting`, `game_left` | Animaux d'un gisement de fourrures ; chaque cargaison en prend un, qui revient plus tard |
| Paysage | `Landscape` | Palmeraie (`PALMS`), forêt vierge (`JUNGLE`), prairie (`MEADOW`), savane (`SAVANNA`), mangrove (`MANGROVE`), falaise (`CLIFF`) ou plage (`BEACH`) ; il décide des arbres qui y poussent |
| Forêt | `Forest` | Tous les arbres de la carte, chacun désigné par son rang ; ceux qui sont abattus sont retenus par la partie |
| Végétation | `Vegetation` | Arbres, plantes et rochers affichés |
| Détails du sol | `GroundCover` | Herbes, fleurs, cailloux et bois mort, affichés de près seulement |
| Gisement | `Deposit` | Lieu d'une île où se trouve une ressource autre que le bois. Sauvage au départ (`WILD`) |
| Exploitation | `OpeningSystem`, `ExploitationSystem` | Ce qu'un port bâtit sur un gisement : champ, carrière, mine, camp de trappeurs ou plantation. Elle travaille ensuite seule, avec ses ouvriers et sa charrette. Le joueur la choisit dans le menu du port, puis montre le gisement (`OpeningPlacement`). Le port retient les siennes (`Port.opened`) |
| Paroi | `Deposit.rock` | Rocher qui domine un gisement de pierre ou d'or ; purement visuel |
| Stock | `Stockpile` | Cargaisons en attente dans un port, comptées par ressource |
| Réparation | `Repair` | Coque rendue à un navire proche d'un de ses ports : très lente et gratuite, ou rapide et payante sur ordre |
| Réparation payée d'avance | `repair_credit` | Coque déjà payée, pas encore réparée |
| Collision | `CollisionSystem` | Deux coques qui se touchent : elles s'écartent et glissent, sans dégâts |
| Canons d'un port | `PortCannon` | Tir d'un port sur l'ennemi le plus proche |
| Prix | `Cost` | Ressources demandées pour construire, payées par une seule colonie |
| Construction | `Construction` | Navire en préparation dans un port ; réserve une place dans la flotte |
| Explorateur | `Explorer` | Passager d'un navire, consommé pour fonder un port |
| Fondation | `Founding` | Création d'un port par un explorateur sur un emplacement réservé |
| Europe | `Europe` | Bord de carte où partent les cargaisons |
| Vent | `Wind` | Souffle commun à toute la carte, qui tourne régulièrement ; il accélère ou ralentit les navires |
| Dérive | `DriftSystem` | Lent déplacement, avec le vent, d'un petit navire vide et sans canon à l'arrêt en mer |
| Tempête | `Storm` | Zone mobile qui ralentit tous les navires, visible par tous |
| Force d'une tempête | `strength` | De 0 à 1 : elle fixe la taille et le ralentissement |
| Vent de tempête | `StormWind`, `gale` | Ce qui plie voiles, palmiers et passants pendant une tempête ; un décor, qui ne ralentit rien |
| Contour d'une tempête | `lobes`, `reach`, `outline` | Forme exacte de la zone, qui change avec le temps |
| Voyage | `Voyage` | Séjour hors carte, entre la sortie et le retour |
| Bordée | `Broadside` | Tir de tous les canons chargés d'un flanc, un boulet par canon |
| Ancre | `AnchorSystem`, `anchor` | Retient près d'une côte un navire dont le joueur l'a jetée ; `anchor` va de 0, levée, à 1, au fond |
| Attitude de tir | `FireStance`, `fire_stance` | Ce qui décide les canons d'un navire à tirer : à volonté `FREE`, sur ordre `ON_COMMAND`, jamais `HOLD` |
| Sorte de canon | `GunType`, `GunStats` | Pierrier (`SWIVEL_GUN`), sacre (`SAKER`), pedrero (`PEDRERO`), culebrina (`CULEBRINA`), canon de 24 livres (`HEAVY_CANNON`) ou grande couleuvrine (`GREAT_CULVERIN`) : chacune à courte (`SHORT`) ou longue (`LONG`) portée |
| Lot | `gun_batch`, `ammo_batch`, `forge_queue` | Canons ou boulets qu'un chantier naval fabrique ensemble (`GunsmithSystem`), puis garde au port, dans sa réserve (`armory`) |
| Embarquer, débarquer un canon | `mount`, `unmount` | Passer un canon du port au navire, ou l'inverse (`GunRack` : les boutons) |
| Canons équipés | `ShipGuns` | Canons montrés sur le navire, posés sur les repères `deckgun` (pont) et `gunport` (sabord) de son modèle |
| Bouche | `muzzle` | Bout du canon, d'où partent le boulet et la fumée |
| Équipage troublé | `shaken` | Touché par des pierriers, il tire et aborde moins bien quelques secondes |
| Bonne distance | `good_min`, `good_max` | Distance où un canon a toute sa chance de toucher |
| Chance de toucher | `hit_chance` | Chance d'un boulet, selon le niveau du navire, la distance et la sorte de canon |
| Munition | `Ammo` | Boulet plein (`ROUND_SHOT`) ou chaîné (`CHAIN_SHOT`). `AmmoChoice` : le choix du joueur |
| Soute à armement | `shots`, `powder`, `magazine_of` | Boulets et charges de poudre d'un navire, à part de sa cale (`MagazineSystem` ; `MagazineRack` : les boutons) |
| Charge de poudre | `powder` | De quoi tirer un boulet. À distinguer de la poudre noire (`GUNPOWDER`), la ressource qui en donne 100 |
| Flanc | `Flank` | Côté d'un navire qui porte ses canons : gauche `larboard`, droit `starboard` |
| Expérience, niveau | `experience`, `level` | Points gagnés en agissant ; ils font monter de niveau, de 1 à 3. Ils valent pour les navires et les soldats. Un port et ses bâtiments n'ont pas d'expérience : leur niveau s'achète, de 1 à 5 |
| Attaque | `Attack` | Ordre de poursuivre un navire et de rester à bonne distance de ses canons |
| Évitement | `Avoidance` | Petit changement de cap d'un navire pour ne pas en toucher un autre |
| Naufrage | `Sinking` | Perte d'un navire sans coque, avec ce qu'il porte |
| Abordage | `Boarding` | Capture d'un navire par un pirate, par un corsaire qui a une lettre de marque, ou par un baleinier de tout camp avec ses baleinières (`boats_out`), que la cible peut repousser (`REPELLED`) |
| Chance d'aborder | `boarding_chance` | Chance de prendre la cible au bout du contact, selon le niveau des deux navires |
| Équipage repoussé | `FAILED`, `boarding_wait` | Abordage raté, et attente avant le prochain essai |
| Navire capturé | `CapturedShip` | Navire passé dans la flotte pirate |
| Stade | `ConstructionStage` | Une des quatre étapes visibles d'un navire ou d'un bâtiment en construction |
| Cale de construction | `ShipSlip` | Tablier de bois à côté du port où se voit le navire en construction |
| Saborder | `Scuttle` | Détruire un navire capturé quand la flotte est pleine |
| Navire amiral | `Flagship` | Premier navire d'un joueur ; il devient un radeau au lieu de disparaître |
| Épave à explorer | `Derelict`, `DerelictSystem` | Vieux navire échoué en mer dès le début, que le premier navire arrêté à côté vide de ses cargaisons. Rien à voir avec `Wreck` |
| Épave | `Wreck` | Lieu où le navire amiral a été détruit ; il y reprend ses modules une fois reconstruit |
| Radeau | `Raft` | Ce qui reste du navire amiral jusqu'à sa reconstruction (`rebuild`) dans un port ; personne ne peut l'attaquer |
| Navire de secours | `RescueShip` | Navire envoyé à un joueur qui n'en a plus |
| Palier | `Tier` | Seuil de score qui fixe les limites de navires et de ports |
| Lettre de marque | `letter_of_marque` | Compétence des corsaires français : leurs navires abordent comme ceux des pirates |
| Gros navire | `ShipClass.is_big` | Navire qui a choisi sa classe : frégate, galion, vaisseau de ligne ou baleinier |
| Spécialité | `Skill.Specialty` | Voie qu'un joueur choisit une fois, parmi les trois de son camp (`Skill.SPECIALTIES`). Pirates : contrebande (`SMUGGLING`), piraterie (`PIRACY`), militaire (`MILITARY`). Français : marine royale (`ROYAL_NAVY`), corsaire (`PRIVATEERING`), Négociants (`EAST_INDIA_TREATY`). Espagnols : flotte au trésor (`TREASURE_FLEET`), foi (`FAITH`), fortification (`FORTIFICATION`) |
| Compétence | `Skill`, `SkillSystem` | Avantage permanent d'un joueur, acheté dans l'arbre de sa spécialité. Toutes sont dans `Balance.skill_list`. |
| Point de compétence (PC) | `skill_points` | Ce qui paie une compétence ; à ne pas confondre avec le score |
| Livre de bord | `SkillsScreen` | Écran des compétences : les feuilles à signer (`SpecialtyChoice`), puis l'arbre (`SkillTree`) |
| Quête | `Quest`, `QuestSystem` | But proposé à un joueur, pour une de ses colonies (`port_id`), contre une récompense ; lui seul la connaît |
| Colonie d'origine | `Soldiers.home_port_id` | Colonie dont la caserne a recruté une unité. Connue de l'hôte seul |
| Tranche de quêtes | `quest_slice` | Durée de jeu qui apporte à chaque joueur une quête de chaque origine, à un moment tiré au sort |
| Sorte de quête | `QuestKind` | Entrée de la liste des quêtes : origine (`Origin`), camps, but (`Goal`) et récompense |
| Quête maritime | `QuestKind.Origin.SEA` | Quête qui se joue en mer : convoi, galion ou fourrures. Un joueur peut l'avoir en plus d'une quête de la colonie |
| Navire sans joueur | `Neutral` | Navire d'une quête maritime, au `owner_id` négatif : convoi (`CONVOY`), galion (`GALLEON`) ou corsaires (`CORSAIRS`). Un navire marchand, lui, a un joueur |
| Convoi | `Convoy`, `ConvoySystem` | Groupe de navires sans joueur envoyés pour une quête maritime, galion et corsaires compris. Connu de l'hôte seul |
| Route d'une quête | `Quest.route`, `SeaRoute` | Trajet dessiné à l'encre pour celui qui a la quête ; il ne dit pas où sont les navires |
| Voyageur | `Traveller` | Celui qui débarque au port avec une quête et attend la réponse sur le quai |
| Étage | `Skill.stage` | Un des trois rangs d'un arbre ; il s'ouvre avec des compétences de l'étage précédent |
| Jour et nuit | `DayCycle` | Alternance déduite du temps de la partie : jour, crépuscule (`dusk`), nuit, aurore (`dawn`). La nuit réduit la vue de tous (`vision_share`) ; le petit cadran de la minimap le rappelle (`DayDial`) |
| Ambiance | `Ambience` | Brume du matin, averse légère, lucioles et éclat du couchant, déduits de l'heure et du tirage de la partie (`sky_seed`) ; un décor, à ne pas confondre avec une tempête |
| Phase de la lune | `DayCycle.Moon`, `DayCycle.moon` | Croissant (`CRESCENT`), demi-lune (`HALF`) ou pleine lune (`FULL`) : une par nuit, elle change la lumière et non la vue |
| Lanterne | `NightLamp` | Lumière chaude d'un navire, d'un bâtiment ou d'un groupe à terre, allumée la nuit |
| Rendu peint | `PaintDisplay` | Repeint l'image du jeu : îles et mer au pinceau, le reste net et cerné d'encre |
| Minimap | `Minimap` | Carte réduite de toute la partie, dans une montre-boussole (`Case`, `Ring`) tournée comme la caméra |
| Aiguille du vent | `Minimap.wind_way` | Aiguille rouge de la montre, qui montre où le vent pousse |
| Angle de la vue | `MatchCamera.yaw` | Angle dont le joueur a tourné la caméra, 0 au nord. Les shaders le lisent dans `view_turn` |
| Menu du port | `PortMenu` | Menu en cercle autour d'un port choisi : constructions, exploitations, agrandissement, stock, charrettes, travaux et raffinage |
| Menu d'un bâtiment | `BuildingMenu` | Menu en cercle autour d'un bâtiment, d'une exploitation ou d'un chantier : niveau, effet, travaux, amélioration, réparation, arrêt d'un atelier (`BuildingActions` : ses boutons). La taverne a `BarracksMenu`, le Fort est dans celui du port (`PortActions`) ; `BarracksActions` : leurs boutons communs |
| Groupe du menu | `PortActions.Group` | Bâtir, agrandir ou exploiter : les actions que montre le cercle |
| Barre de commande | `ControlBar` | Bas de l'écran : la minimap et, dès que des navires ou des soldats sont sélectionnés, leur état et leurs actions |
| Onglet d'un navire | `ShipPanel.Tab` | Page de la barre d'un navire : caractéristiques (`STATS`), cale (`HOLD`) ou armes (`ARMS`) |
| Action | `BarAction` | Bouton d'un menu en cercle qui donne un ordre (`ActionRing` : le cercle de boutons) |
| Écran de lancement | `HomeScreen` | Premier écran : titre et boutons, posés sur un décor animé (`TitleScene`) |
| Brouillard de guerre | `FogOfWar` | Masque les navires ennemis hors de vue. Il se voit comme une carte au trésor (`FogDisplay`) |
| Exploration | `Exploration` | Ce qu'un joueur a déjà vu de la carte, dessiné à l'encre une fois hors de vue |
| Hôte | `Host` | Machine du joueur qui calcule la partie |
| Ordre | `Order` | Demande d'un joueur, validée par l'hôte |
| Simulation | `Simulation` | Les règles et l'état de la partie, sans affichage |
| Vue d'un joueur | `PlayerView` | Ce que l'hôte envoie à un joueur, filtré par le brouillard |
| Réglages | `Balance` | Fichier unique de toutes les valeurs chiffrées |
| Événement | `MatchEvent` | Fait ponctuel annoncé aux joueurs |
| Système | `GameSystem` | Une règle du jeu, exécutée à chaque pas de la simulation |
| Client | `MatchClient` | Lien entre l'affichage d'un joueur et l'hôte |
| Configuration de partie | `MatchConfig` | Choix faits avant le départ : civilisations, départs, score à atteindre |
| Salon | `Lobby` | Attente avant la partie : civilisations choisies et score à atteindre |
| Pause | `set_paused`, `paused_by`, `PauseScreen` | Partie arrêtée pour tous par un joueur, jusqu'à ce que l'un d'eux la reprenne |
| Style cartoon | `ArtStyle.is_cartoon` | Décor dessiné et plus léger, que chaque joueur choisit pour lui seul dans le salon (`CartoonPlants` : la planche des arbres, plantes et rochers) |
| Partie d'essai | `is_trial` | Partie aux attentes divisées, aux réserves pleines et avec un navire de chaque classe (`starting_fleet`), pour tester vite |
| Session | `NetSession` | Connexion entre l'hôte et ses invités, du salon à la fin de la partie |
| Adversaire de l'ordinateur | `ComputerPlayer` | Joueur sans personne derrière, ajouté par l'hôte dans le salon |
| Absent | `is_absent` | Joueur déconnecté dont la place reste réservée |
| Jeton de retour | `RejoinTokens` | Secret donné à un invité au départ, qui seul rend sa place |
| Témoin | `witnesses` | Joueur qui voit un événement, ou qu'il concerne |
