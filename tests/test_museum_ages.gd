extends TestSuite
## The museum's Hall of Ages: the dial and the line agree, and the cat can be made whole.

const PROPS := "res://game/props/generated/museum_"


func test_museum_ages_line_turns_the_dial() -> void:
	var line := _add("age_line")
	var dial := _add("time_dial")
	await get_tree().process_frame
	line.call(&"stand", Vector3(0.1, 0.0, 5 * 1.45))
	equal(dial.get(&"age"), 5, "age after standing on the Jurassic")
	line.call(&"stand", Vector3(3.0, 0.0, 5 * 1.45))
	equal(dial.get(&"age"), 5, "age after stepping off")
	line.call(&"stand", Vector3(0.0, 4.0, 2 * 1.45))
	equal(dial.get(&"age"), 5, "age when walking on the gallery above")
	line.call(&"stand", Vector3(0.0, 0.0, 12 * 1.45))
	equal(dial.get(&"age"), 12, "age at the last mark")
	equal(MuseumAges.describe(12), "", "the last mark's name")
	line.queue_free()
	dial.queue_free()


func test_museum_ages_cat_needs_every_bone() -> void:
	var cat := _add("running_cat")
	var lost := _add("lost_bone") # An upper arm bone.
	await get_tree().process_frame
	check(not cat.call(&"put", "humerus", "ulna"), "a bone went into the wrong cradle")
	for bone: String in CatBones.BONES:
		check(not cat.call(&"is_whole"), "whole before its %s was back" % bone)
		check(cat.call(&"put", bone, bone), "%s did not go in" % bone)
	check(cat.call(&"is_whole"), "not whole with every bone")
	check(not cat.call(&"put", "ulna", "ulna"), "a bone went in twice")
	check(lost.get(&"returned"), "the lost bone is still lying about")
	var saved: Dictionary = cat.call(&"capture")
	cat.queue_free()
	lost.queue_free()
	var again := _add("running_cat")
	again.call(&"restore", JSON.parse_string(JSON.stringify(saved)))
	check(again.call(&"is_whole"), "the bones were forgotten")
	again.queue_free()
	await get_tree().process_frame


func _add(id: String) -> Node:
	var made := (load(PROPS + id + ".tscn") as PackedScene).instantiate()
	add_child(made)
	return made
