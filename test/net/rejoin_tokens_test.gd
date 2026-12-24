extends GdUnitTestSuite


func test_tokens_survive_a_restart_and_go_only_to_their_host() -> void:
	var path: String = create_temp_dir("rejoin") + "/tokens.cfg"
	var before := RejoinTokens.new(path)
	before.remember("100.64.0.1", "ancien")
	before.remember("100.64.0.2", "autre hôte")
	before.remember("100.64.0.1", "récent")
	var after := RejoinTokens.new(path)
	assert_array(after.for_address("100.64.0.1")).is_equal(["récent", "ancien"])
	assert_array(after.for_address("10.0.0.1")).is_empty()


func test_only_recent_tokens_are_kept() -> void:
	var tokens := RejoinTokens.new()
	for index: int in RejoinTokens.MAX_KEPT + 3:
		tokens.remember("100.64.0.1", str(index))
	assert_int(tokens.for_address("100.64.0.1").size()).is_equal(RejoinTokens.MAX_KEPT)
