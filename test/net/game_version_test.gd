extends GdUnitTestSuite

var _setting: String
var _commit: String


func before_test() -> void:
	_setting = ProjectSettings.get_setting("application/config/version")
	_commit = OS.get_environment(GameVersion.COMMIT_VARIABLE)


func after_test() -> void:
	ProjectSettings.set_setting("application/config/version", _setting)
	OS.set_environment(GameVersion.COMMIT_VARIABLE, _commit)


func test_script_and_exported_game_agree_on_the_same_commit() -> void:
	ProjectSettings.set_setting("application/config/version", "1.2.3")
	OS.set_environment(GameVersion.COMMIT_VARIABLE, "abc1234")
	var from_script: String = GameVersion.current()
	ProjectSettings.set_setting("application/config/version", "1.2.3+abc1234")
	OS.set_environment(GameVersion.COMMIT_VARIABLE, "")
	assert_str(GameVersion.current()).is_equal(from_script)


func test_exported_game_keeps_its_own_commit() -> void:
	ProjectSettings.set_setting("application/config/version", "1.2.3+abc1234")
	OS.set_environment(GameVersion.COMMIT_VARIABLE, "fffffff")
	assert_str(GameVersion.current()).is_equal("1.2.3+abc1234")
