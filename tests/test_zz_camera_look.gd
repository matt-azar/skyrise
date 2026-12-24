extends TestSuite

var _out := "/tmp/cam/out"
var _eye: Camera3D
var _t := 0


func _save(name_: String) -> void:
	for i: int in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_out + "/" + name_ + ".jpg", 0.92)
	print("shot ", name_, " ", Time.get_ticks_msec() - _t)
	_t = Time.get_ticks_msec()


func _prop(id: String) -> Node3D:
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	if found == null:
		print("NO PROP ", id)
	return found


func _from(at: Vector3, to: Vector3) -> void:
	_eye.global_transform = game.floors.floor_root.global_transform * Transform3D(Basis.looking_at(to - at), at)


func _wants(what: String) -> bool:
	var only := OS.get_environment("LOOK")
	return only.is_empty() or what in only.split(",")


func test_zz_look() -> void:
	DirAccess.make_dir_recursive_absolute(_out)
	await start_game()
	await game.floors.load_floor(44)
	game.elevator.place_at(44)
	await physics_frames(5)
	var root := game.floors.floor_root
	game.player.place(root.to_global(Vector3(-13, 0.02, -12)))
	await physics_frames(10)
	print("place ", Lull.of(root).player_place())
	_eye = Camera3D.new()
	_eye.fov = 60
	add_child(_eye)
	_t = Time.get_ticks_msec()
	var views := {"photos": [Vector3(-12.4, 1.65, -12.2), Vector3(-12.2, 1.4, -14.8)], "press": [Vector3(-15.05, 1.25, -10.1), Vector3(-15.68, 1.05, -10.4)], "studio_cam": [Vector3(-14.0, 1.6, -11.2), Vector3(-13.0, 1.2, -12.3)], "studio_front": [Vector3(-11.6, 1.4, -11.7), Vector3(-13.0, 1.25, -12.3)],
		"backdrop": [Vector3(-12.6, 1.6, -12.3), Vector3(-8.4, 1.3, -12.3)], "trunk": [Vector3(-10.4, 1.5, -13.3), Vector3(-10.45, 0.5, -14.5)], "desk": [Vector3(-14.4, 1.6, -13.2), Vector3(-15.7, 1.1, -13.6)],
		"finish": [Vector3(-13.85, 1.6, -13.5), Vector3(-13.85, 0.85, -14.5)], "light_table": [Vector3(-11.9, 1.6, -13.6), Vector3(-11.9, 0.9, -14.5)], "customers": [Vector3(-9.35, 1.6, -11.0), Vector3(-9.35, 1.4, -9.1)],
		"sofa": [Vector3(-13.2, 1.6, -12.0), Vector3(-13.6, 1.1, -9.2)], "coat": [Vector3(-12.1, 1.6, -10.4), Vector3(-12.1, 1.4, -9.1)], "wide": [Vector3(-15.6, 1.8, -9.6), Vector3(-10, 1.0, -13.2)], "wide2": [Vector3(-8.4, 1.8, -14.4), Vector3(-13.5, 0.9, -10.6)],
		"dark_bench": [Vector3(-17.6, 1.65, -12.4), Vector3(-18.1, 1.1, -14.6)], "dark_enl": [Vector3(-18.9, 1.5, -13.3), Vector3(-19.2, 1.25, -14.5)], "dark_counter": [Vector3(-17.7, 1.6, -11.4), Vector3(-17.7, 1.2, -9.3)], "dark_wide": [Vector3(-16.3, 1.7, -9.7), Vector3(-19.4, 1.0, -13.5)], "dark_lights": [Vector3(-17.3, 1.6, -11.4), Vector3(-16.0, 1.4, -11.3)], "dark_blind": [Vector3(-17.4, 1.5, -11.4), Vector3(-19.9, 1.4, -11.2)], "sign": [Vector3(-14.4, 1.6, -11.9), Vector3(-16, 2.2, -12.0)]}
	_eye.make_current()
	if _wants("white"):
		(_prop("CameraLights") as LullCameraLights).throw(1)
	for view: String in views:
		if _wants("views") or _wants(view):
			_from(views[view][0], views[view][1])
			await _save(view)
	if not _wants("plates") and not _wants("trip"):
		return
	# Pictures of the club.
	var press := _prop("CameraPress") as LullCameraPress
	var album := _prop("CameraBasket") as LullCameraAlbum
	var expo := press.get(&"_exposure") as LullCameraExposure
	expo.crowd.look_around(press)
	print("spots ", expo.crowd.spots.size())
	var places := {"hall": [Vector3(-13.5, 1.62, 7.2), Vector3(0, 0.9, 10.6)], "stage": [Vector3(-5.5, 1.62, 10.0), Vector3(5, 1.2, 10.5)], "bar": [Vector3(-13.2, 1.62, 13.0), Vector3(-17.2, 1.1, 8.6)], "tables": [Vector3(-3.0, 1.62, 7.0), Vector3(-9.0, 0.7, 12.5)], "floor": [Vector3(3.6, 2.2, 10.5), Vector3(-9, 0.6, 10)], "lounge": [Vector3(-11.6, 1.62, 5.0), Vector3(-11.2, 1.0, -7.5)]}
	for id: String in (places if _wants("plates") else {}):
		_from(places[id][0], places[id][1])
		game.player.place(root.to_global(places[id][0] as Vector3 + Vector3.DOWN * 1.6))
		await physics_frames(3)
		var wide := 2.0 * atan(tan(deg_to_rad(LullCameraPress.FIELD / 2.0)) * LullCameraExposure.SHAPE)
		var seen := expo.crowd.in_view(_eye.global_transform, deg_to_rad(LullCameraPress.FIELD), wide, 28)
		print(id, " in view ", seen.size(), " ", seen.map(func(s: Dictionary) -> String: return s.who))
		for count: int in ([2, 28] if id == "hall" else [28]):
			var picture := await expo.take(_eye.global_transform, LullCameraPress.FIELD, seen.slice(0, count))
			picture.save_png(_out + "/plate_%s_%d.png" % [id, count])
			album.plates.clear()
			album.add_plate(picture, id)
			await physics_frames(60)
			print("plate ", id, count)
	if not _wants("trip"):
		return
	# One whole trip with the player's own eyes.
	_eye.clear_current()
	game.player.camera.make_current()
	game.player.place(root.to_global(Vector3(-8.5, 0.02, 7.2)))
	await look_at_point(root.to_global(Vector3(1, 0.9, 10.5)))
	press.call(&"_take", game.player)
	await physics_frames(40)
	await _save("in_hand")
	album.peopled = 6
	press.call(&"_raise", game.player)
	await physics_frames(20)
	await _save("raised")
	press.shoot()
	await physics_frames(3)
	await _save("after_flash")
	await physics_frames(120)
	press.lower()
	var plate: Dictionary = album.plates[-1]
	Hands.of(game.player).discard()
	album.bathe(true)
	album.bath = 0.01
	await physics_frames(10)
	var stand := _prop("CameraBench") as LullCameraEnlarger
	game.player.place(stand.to_global(Vector3(-0.6, 0.02, 0.9)), 0.0)
	await physics_frames(5)
	(stand.get(&"_station") as PropStation).use(game.player)
	await physics_frames(60)
	await _save("enlarger")
	stand.which = album.negatives.size() - 1
	stand.light = 3.0
	stand.to_tray()
	await physics_frames(70)
	stand.bath = 0.45
	await physics_frames(5)
	await _save("tray_half")
	stand.bath = 1.0
	await physics_frames(5)
	await _save("tray_done")
	(stand.get(&"_station") as PropStation).leave()
	await physics_frames(40)
	stand.step = LullCameraEnlarger.Step.CHOOSE
	var made := album.add_print(plate, {})
	made["wet"] = false
	for look: Dictionary in [{"dark": 1.6}, {"pale": 0.6, "dark": -1.0}, {"stain": 0.8}]:
		var other := album.add_print(plate, look)
		other.where = ["line:0", "line:1", "line:2"][album.prints.size() - 2]
	album.changed.emit()
	album.give(game.player, made)
	await physics_frames(30)
	await _save("print_low")
	Hands.of(game.player).item.on_use.call(game.player)
	await physics_frames(40)
	await _save("print_up")
	Hands.of(game.player).item.on_use.call(game.player)
	made["trimmed"] = true
	made["folder"] = true
	album.give(game.player, made)
	await physics_frames(30)
	Hands.of(game.player).item.on_use.call(game.player)
	await physics_frames(50)
	await _save("folder")
	Hands.of(game.player).discard()
	made["where"] = "wall:1"
	album.changed.emit()
	_eye.make_current()
	_from(Vector3(-17.7, 1.6, -11.0), Vector3(-17.7, 1.6, -9.3))
	await _save("line")
	_from(Vector3(-13.7, 1.7, -10.4), Vector3(-13.7, 1.7, -9.1))
	await _save("wall")
	game.player.camera.make_current()
	var cam := _prop("CameraPortrait") as LullCameraStudio
	game.player.place(cam.to_global(Vector3(0, 0.02, 0.9)), cam.global_rotation.y)
	await physics_frames(5)
	(cam.get(&"_station") as PropStation).use(game.player)
	await physics_frames(70)
	await _save("glass")
	cam.focus = 0.62
	(cam.get(&"_glass") as ShaderMaterial).set_shader_parameter(&"blur", 0.0)
	await _save("glass_sharp")
	for i: int in 4:
		album.plates.clear()
		await cam.shoot(game.player)
		await physics_frames(60)
		album.texture(album.plates[-1].id).get_image().save_png(_out + "/portrait_%d.png" % i)
