class_name GameVersion
extends RefCounted

## Rempli par scripts/play.sh.
const COMMIT_VARIABLE: String = "PIRATE_RTS_COMMIT"


## Contient le commit, ajouté par l'export dans le .exe et par le script de
## lancement sinon : deux joueurs ont la même version s'ils ont le même code.
static func current() -> String:
	var version: String = ProjectSettings.get_setting("application/config/version")
	var commit: String = OS.get_environment(COMMIT_VARIABLE)
	if version.contains("+") or commit.is_empty():
		return version
	return "%s+%s" % [version, commit]
