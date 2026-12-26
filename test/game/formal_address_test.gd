extends GdUnitTestSuite
## Le jeu vouvoie le joueur : aucun texte affiché ne le tutoie.

const FOLDERS: Array[String] = ["res://game", "res://net", "res://sim", "res://ui"]
## `\w` ignore les lettres accentuées.
const LETTER: String = "\\wà-ÿ'-"
const FAMILIAR: Array[String] = [
	"tu", "toi", "te", "ton", "ta", "tes", "t'[a-zà-ÿ]+",
	# Verbes déjà lus dans le jeu, à l'impératif.
	"amène", "approche(-l[a-z]+| d'abord)", "attends", "choisis", "clique", "construis", "débarque-l[a-z]+",
	"décharge d'abord", "donne-l[a-z]+", "envoie", "fais", "laisse le", "mets", "prends", "ramène",
	"reconstruis", "reviens", "vends",
]


func test_no_text_speaks_to_the_player_as_a_friend() -> void:
	var quoted := RegEx.create_from_string('"((?:[^"\\\\]|\\\\.)*)"')
	var familiar := RegEx.create_from_string(
		"(?i)(?<![%s])(%s)(?![%s])" % [LETTER, "|".join(FAMILIAR), LETTER]
	)
	var texts: int = 0
	for path: String in _files():
		for line: String in FileAccess.get_file_as_string(path).split("\n"):
			if line.strip_edges().begins_with("#"):
				continue
			for found: RegExMatch in quoted.search_all(line):
				# Le « n » d'un retour à la ligne cacherait le mot suivant.
				var text: String = found.get_string(1).replace("\\n", " ")
				# Un texte a une espace ou une majuscule ; le reste est un nom du code.
				if not text.contains(" ") and text == text.to_lower():
					continue
				texts += 1
				assert_object(familiar.search(text)).override_failure_message(
					"%s : « %s »" % [path, text]
				).is_null()
	assert_int(texts).is_greater(500)


func _files() -> Array[String]:
	var found: Array[String] = []
	var folders: Array[String] = FOLDERS.duplicate()
	while not folders.is_empty():
		var folder: String = folders.pop_back()
		for name: String in DirAccess.get_directories_at(folder):
			folders.append(folder.path_join(name))
		for name: String in DirAccess.get_files_at(folder):
			if name.get_extension() in ["gd", "tscn"]:
				found.append(folder.path_join(name))
	return found
