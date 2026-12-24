class_name GameVersion
extends RefCounted


## L'export y ajoute le commit : deux fichiers .exe différents ont deux versions.
static func current() -> String:
	return ProjectSettings.get_setting("application/config/version")
