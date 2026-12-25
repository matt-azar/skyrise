extends TestSuite
## The binary copies that floors are read from.

const SCENE := "res://game/props/generated/office_chair.tscn"


func test_a_copy_gives_the_same_scene() -> void:
	QuickScenes.start()
	var text := _read_text()
	QuickScenes.keep(SCENE, text)
	check(QuickScenes.has_copy(SCENE), "no copy was kept")
	QuickScenes.missed()
	var scene := ResourceLoader.load(SCENE, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	check(SCENE not in QuickScenes.missed(), "the text was read")
	equal(scene.resource_path, SCENE, "the scene's own file")
	var before := text.instantiate()
	var after := scene.instantiate()
	equal(after.scene_file_path, before.scene_file_path, "the prop's file")
	equal(_names(after), _names(before), "what is in it")
	before.free()
	after.free()


func test_a_copy_can_be_asked_for() -> void:
	QuickScenes.start()
	QuickScenes.keep(SCENE, _read_text())
	QuickScenes.missed()
	for time: String in ["first", "second"]: # The second time it is known already.
		equal(QuickScenes.ask(SCENE), OK, "asking the %s time" % time)
		var scene := QuickScenes.take(SCENE) as PackedScene
		check(SCENE not in QuickScenes.missed(), "the text was read the %s time" % time)
		equal(scene.resource_path, SCENE, "the scene's own file the %s time" % time)
		check(load(SCENE) == scene, "it is read again the %s time" % time)
		var chair := scene.instantiate()
		equal(chair.scene_file_path, SCENE, "the prop's file the %s time" % time)
		chair.free()


func test_a_missing_copy_falls_back_to_the_text() -> void:
	QuickScenes.start()
	var copy := QuickScenes.copy_of(SCENE)
	var was_there := QuickScenes.has_copy(SCENE)
	QuickScenes._is_there[SCENE] = false
	QuickScenes.missed()
	var scene := ResourceLoader.load(SCENE, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	check(scene != null and scene.can_instantiate(), "nothing was read")
	check(SCENE in QuickScenes.missed(), "it is not listed as read from text")
	QuickScenes._is_there[SCENE] = was_there
	check(QuickScenes._name(SCENE, "other contents") != copy.get_file(), "a changed scene would still use the old copy")


func test_only_generated_scenes_have_copies() -> void:
	check(QuickScenes.is_wanted("res://floors/lobby/generated.tscn"), "not the floors")
	for path: String in ["res://floors/lobby/floor.tscn", "res://floors/lobby/lit.tscn", "res://game/main.tscn", "res://game/core/game.gd"]:
		check(not QuickScenes.is_wanted(path), path)


func _read_text() -> PackedScene:
	var was := QuickScenes.has_copy(SCENE)
	QuickScenes._is_there[SCENE] = false
	var scene := ResourceLoader.load(SCENE, "", ResourceLoader.CACHE_MODE_REPLACE) as PackedScene
	QuickScenes._is_there[SCENE] = was
	return scene


func _names(root: Node) -> Array:
	return root.find_children("*", "", true, false).map(func(node: Node) -> String: return "%s %s" % [node.get_path_to(root), node.get_class()])
