class_name ArtStyle
extends RefCounted
## Style de l'affichage, réaliste ou cartoon. Chaque joueur choisit le sien dans le salon ; ni
## l'hôte ni les autres joueurs n'en savent rien. Il ne change plus une fois la partie ouverte.

const FILE: String = "user://display.cfg"
## Les camps qui ont leurs dessins. Les autres gardent le style réaliste.
const DRAWN_FACTIONS: Array[int] = [Faction.ISLANDER]

## Ce que le joueur a coché, gardé d'une partie à l'autre.
static var is_wanted: bool = false
## Ce qui s'affiche.
static var is_cartoon: bool = false


static func load_choice(path: String = FILE) -> void:
	var file := ConfigFile.new()
	is_wanted = file.load(path) == OK and file.get_value("display", "cartoon", false) == true


static func choose(cartoon: bool, path: String = FILE) -> void:
	is_wanted = cartoon
	var file := ConfigFile.new()
	file.set_value("display", "cartoon", cartoon)
	if file.save(path) != OK:
		push_warning("Style non enregistré : %s" % path)


static func is_offered_to(faction: int) -> bool:
	return faction in DRAWN_FACTIONS


## À appeler avant de créer un écran. Sans camp, comme à l'accueil, il est réaliste.
static func dress_for(faction: int) -> void:
	is_cartoon = is_wanted and is_offered_to(faction)
