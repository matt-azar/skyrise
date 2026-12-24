extends TestSuite
## The pictures in the lobby, on the mezzanine and in the office.

const LOBBY := 1
const MEZZANINE := 2
const OFFICE := 30


func test_every_picture_is_known_and_recorded() -> void:
	var sources := FileAccess.get_file_as_string("res://docs/assets.csv")
	for id: String in ArtMesh.data().works:
		var work := ArtMesh.work(id)
		var picture := load(ArtMesh.FOLDER + id + ".jpg") as Texture2D
		check(picture != null, "no picture for " + id)
		if picture != null:
			check(absf(picture.get_size().aspect() - float(work.shape)) < 0.01, id + " would be stretched")
		check(sources.contains("art/artwork/%s.jpg" % id) or id.begins_with("hour_"), id + " is not in docs/assets.csv")
	for floor_id: String in ["lobby", "office"]:
		for prop: Dictionary in Building.read_json("res://data/floors/%s.json" % floor_id).props:
			var values: Dictionary = prop.get("set", {})
			if values.has("picture"):
				check(not ArtMesh.work(values.picture).is_empty(), "%s hangs an unknown picture" % prop.id)
			if values.has("frame"):
				check(ArtMesh.FRAMES.has(values.frame), "%s has an unknown frame" % prop.id)


func test_pictures_hang_on_walls_and_clear_of_things() -> void:
	for level: int in [LOBBY, OFFICE]:
		await _enter(level)
		var space := game.get_world_3d().direct_space_state
		var found := 0
		for node: Node in _props().get_children():
			var picture := node as FramedPicture
			if picture == null:
				continue
			found += 1
			var out := picture.global_basis.z
			for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1), Vector2.ZERO]:
				var spot := picture.to_global(Vector3(corner.x * picture.outer.x * 0.49, corner.y * picture.outer.y * 0.49, 0))
				var ray := PhysicsRayQueryParameters3D.create(spot + out * 0.3, spot - out * 0.1, 1)
				var hit := space.intersect_ray(ray)
				check(not hit.is_empty(), "%s has no wall behind it" % picture.name)
				if not hit.is_empty(): # Wall linings are not solid, so pictures on them stand a little off.
					var gap := out.dot(spot - (hit.position as Vector3))
					check(gap > 0.0 and gap < 0.05, "%s is %.3f m off the wall, or behind something" % [picture.name, gap])
			var foot := picture.global_position.y - picture.outer.y / 2.0 - FramedPicture.LABEL_GAP - 0.044
			var ground := Building.elevation(game.floors.level) + (Building.elevation(MEZZANINE) - Building.elevation(LOBBY) if foot > 3.6 and level == LOBBY else 0.0)
			check(foot - ground > 0.6 and foot - ground < 1.5, "%s hangs at %.2f" % [picture.name, foot - ground])
		check(found >= 12, "only %d pictures on level %d" % [found, level])


func test_a_label_can_be_read() -> void:
	await _enter(LOBBY)
	var picture := _prop("ArtBlueMorning") as FramedPicture
	await _stand(picture, 1.6)
	var station := picture.get_node(^"Station") as PropStation
	await use(station, "the painting")
	check(station.in_use(), "not looking at the painting")
	var far := station.view.global_position
	await press(&"interact")
	await get_tree().create_timer(0.7).timeout
	check(station.in_use(), "reading the label left the painting")
	check(station.view.global_position.y < far.y - 0.3, "the view did not go down to the label")
	var texts := PackedStringArray()
	for label: Label3D in picture.find_children("*", "Label3D", true, false):
		texts.append(label.text)
	check("Blue Morning" in texts and "George Bellows, 1909" in texts, "the label says " + ", ".join(texts))
	station.leave()


func test_a_picture_light_is_remembered() -> void:
	await _enter(MEZZANINE)
	var picture := _prop("ArtRioDeLuz") as FramedPicture
	check(picture.lit, "the light should start on")
	picture.switch(false)
	await game.floors.load_floor(OFFICE)
	await game.floors.load_floor(MEZZANINE)
	check(not (_prop("ArtRioDeLuz") as FramedPicture).lit, "the light came back on")


func test_a_crooked_picture_can_be_straightened() -> void:
	await _enter(MEZZANINE)
	var iris := _prop("ArtReadingIrisSwertii") as FramedPicture
	check(not iris.is_straight(), "it should start crooked")
	iris.straighten()
	await get_tree().create_timer(0.7).timeout
	check(iris.is_straight(), "it is still crooked")
	await game.floors.load_floor(OFFICE)
	var noon := _prop("CorridorPrintsE") as FramedPicture
	var lean := noon.crooked
	await _stand(noon, 1.1)
	await press(&"interact")
	await get_tree().create_timer(0.7).timeout
	check(noon.is_straight(), "Noon is still crooked")
	await _stand(noon, 1.1)
	equal(game.player.target, noon.get_node(^"Station"), "what is in front once it is straight")
	await game.floors.load_floor(MEZZANINE)
	check((_prop("ArtReadingIrisSwertii") as FramedPicture).is_straight(), "the iris went crooked again")
	await game.floors.load_floor(OFFICE)
	equal((_prop("CorridorPrintsE") as FramedPicture).crooked, -lean, "the way Noon leans on the next visit")


func test_one_painting_opens() -> void:
	await _enter(OFFICE)
	var picture := _prop("CornerPicture") as FramedPicture
	var card := picture.get_node(^"Card") as Document
	check(not card.enabled, "the card can be read through the painting")
	await _stand(picture, 1.1)
	equal(game.player.target, picture.find_child("Station", true, false), "the middle of the painting")
	await use(picture.get("_edge") as Interactable, "the edge of the frame")
	await get_tree().create_timer(1.2).timeout
	check(bool(picture.get("is_open")), "it did not open")
	await use(card, "the card")
	check(card.player != null, "the card cannot be read")
	card.leave()
	await game.floors.load_floor(LOBBY)
	await game.floors.load_floor(OFFICE)
	check(bool(_prop("CornerPicture").get("is_open")), "it was found shut again")


func test_cubicles_have_things_pinned_up() -> void:
	await _enter(OFFICE)
	var kinds: Dictionary[int, Mesh] = {}
	var bare := 0
	for node: Node in _props().get_children():
		if not String(node.name).begins_with("CubiclePins"):
			continue
		var names: Array = node.call("names")
		if names.is_empty():
			bare += 1
			continue
		var mesh := (node.find_children("*", "MeshInstance3D", false, false)[0] as MeshInstance3D).mesh
		var desk := int(node.get("desk"))
		check(kinds.get(desk, mesh) == mesh, "cubicles with the same things should share a mesh")
		kinds[desk] = mesh
		for i: int in names.size():
			node.call("look", i)
			check(not Captions.showing(self).is_empty(), "nothing to say about " + String(names[i]))
	equal(kinds.size(), 8, "kinds of cubicle")
	check(bare > 0 and bare < 5, "%d bare cubicles" % bare)
	var pins := _prop("CubiclePins_1_1") as Node3D
	game.player.place(pins.to_global(Vector3(-0.2, 0.02, 0.75)), PI / 2.0, 0.0)
	await physics_frames(10)
	var station := pins.get_node(^"Station") as PropStation
	await use(station, "the pinned things")
	for i: int in (pins.call("names") as Array).size():
		await press(&"interact")
		equal(int(pins.get("looking_at")), i, "the thing being looked at")
	await press(&"interact")
	check(not station.in_use(), "the last press should step away")
	for id: String in ["DeskTrophySoftball", "DeskPhotoBeach", "CornerPhoto"]:
		_prop(id).call("pick_up")
		check(not Captions.showing(self).is_empty(), id + " says nothing")


func test_sculptures_turn_and_the_map_lights() -> void:
	await _enter(LOBBY)
	for id: String in ["ArtSculptureWest", "ArtSculptureEast"]:
		var sculpture := _prop(id)
		check(not sculpture.is_processing(), id + " should cost nothing until pushed")
		sculpture.call("push")
		check(sculpture.is_processing() and float(sculpture.get("speed")) > 1.0, id + " did not turn")
		sculpture.set("speed", 0.02)
		await settle()
		check(not sculpture.is_processing(), id + " never stops")
	var map := _prop("ArtCityRelief") as Node3D
	game.player.place(map.to_global(Vector3(0, 0, 1.1)) * Vector3(1, 0, 1), PI / 2.0, 0.0)
	await physics_frames(10)
	for child: Node in map.get_children():
		if child is Interactable and (child as Interactable).prompt.contains("star"):
			await use(child as Interactable, "the star")
	check(bool(map.get("lit")), "the star did not light")
	await game.floors.load_floor(OFFICE)
	await game.floors.load_floor(LOBBY)
	check(bool(_prop("ArtCityRelief").get("lit")), "the star was forgotten")


func _enter(level: int) -> void:
	await start_game()
	if game.floors.level != level:
		await game.floors.load_floor(level)
	await physics_frames(3)


func _props() -> Node:
	return game.floors.floor_root.get_node(^"Generated/Props")


func _prop(id: String) -> Node:
	return _props().get_node(id)


## Puts the player in front of something on a wall, looking at its middle.
func _stand(thing: Node3D, away: float) -> void:
	var spot := thing.to_global(Vector3(0, 0, away))
	spot.y = Building.elevation(game.floors.level) + 0.02
	game.player.place(spot, thing.global_rotation.y, 0.0)
	await physics_frames(10)
	await look_at_point(thing.global_position)
