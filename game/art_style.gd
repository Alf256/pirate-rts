class_name ArtStyle
extends RefCounted
## Style de l'affichage, réaliste ou cartoon. Chaque joueur choisit le sien dans le salon ; ni
## l'hôte ni les autres joueurs n'en savent rien. Il ne change plus une fois la partie ouverte.

const FILE: String = "user://display.cfg"

static var is_cartoon: bool = false


static func load_choice(path: String = FILE) -> void:
	var file := ConfigFile.new()
	is_cartoon = file.load(path) == OK and file.get_value("display", "cartoon", false) == true


static func choose(cartoon: bool, path: String = FILE) -> void:
	is_cartoon = cartoon
	var file := ConfigFile.new()
	file.set_value("display", "cartoon", cartoon)
	if file.save(path) != OK:
		push_warning("Style non enregistré : %s" % path)
