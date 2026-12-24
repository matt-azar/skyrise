extends TestSuite
## The camera girl's rooms at the Lull: the press camera, the darkroom and the studio.


func _enter(id: String) -> Node3D:
	if game == null:
		await start_game()
		await game.floors.load_floor(44)
		game.elevator.place_at(44)
		await physics_frames(3)
	var found := game.floors.floor_root.get_node_or_null("Generated/Props/" + id) as Node3D
	check(found != null, "no prop called " + id)
	return found


## Puts the player on their feet somewhere on the floor, or beside a prop.
func _stand(at: Vector3, beside: Node3D = null) -> void:
	await wait_until(func() -> bool: return game.player.station == null and float(game.player.get(&"_station_blend")) == 0.0, 2.0, "the camera to come back")
	game.player.place((beside if beside != null else game.floors.floor_root).to_global(at) + Vector3.UP * 0.02)
	await physics_frames(3)


func _handle(prop: Node, prompt: String) -> Interactable:
	for node: Node in prop.find_children("*", "Interactable", true, false):
		if (node as Interactable).prompt.begins_with(prompt):
			return node as Interactable
	check(false, "%s has nothing to %s" % [prop.name, prompt])
	return null


func _start(prop: Node3D, at: Vector3) -> PropStation:
	await _stand(at, prop)
	var station := prop.get_node(^"Station") as PropStation
	await use(station, String(prop.name))
	await wait_until(func() -> bool: return station.get(&"_armed"), 1.0, "the station to be ready")
	return station


func _held() -> Held:
	return Hands.of(game.player).item


## Hangs the print in the player's hands on a place, and looks for it there.
func _hang(places: LullCameraPlaces, i: int, from: Vector3) -> void:
	await _stand(from, places)
	await physics_frames(25)
	var handles: Array[Interactable] = places.get(&"_handles")
	await use(handles[i], "a place on " + places.name)
	check(not places.album.at(places.place(i)).is_empty(), "nothing hangs on " + places.place(i))
	equal(_held(), null, "in hand after hanging it")


func test_jazz_camera_from_plate_to_wall() -> void:
	var press := await _enter("CameraPress") as LullCameraPress
	var album := await _enter("CameraBasket") as LullCameraAlbum
	var lights := await _enter("CameraLights") as LullCameraLights
	await _stand(Vector3(0, 0, 1.0), press)
	await _stand(Vector3(-14.7, 0, -10.4))
	await use(_handle(press, "Pick up"), "the press camera")
	check(Hands.has(game.player, String(LullCameraPress.ID)), "no camera in hand")
	# Two pictures of the hall.
	await _stand(Vector3(-13.5, 0, 7.2))
	await look_at_point(game.floors.floor_root.to_global(Vector3(0, 1.0, 10.6)))
	_held().on_use.call(game.player)
	check(press.is_raised(), "the camera did not come up")
	for i: int in 2:
		await press_shutter(press)
		equal(album.plates.size(), i + 1, "plates taken")
	check(album.plates.all(func(plate: Dictionary) -> bool: return FileAccess.file_exists(LullCameraAlbum.folder().path_join(String(plate.id) + ".webp"))), "a plate has no file")
	equal(press.get(&"_exposure").get(&"crowd").call(&"count"), 0, "people left in the hall")
	press.lower()
	check(not press.is_raised(), "the camera stayed up")
	album.restore(JSON.parse_string(JSON.stringify(album.capture())))
	equal(album.plates.size(), 2, "plates after a save")
	# Into the tank by the red light.
	await _stand(Vector3(-14.7, 0, -10.4))
	await use(_handle(press, "Put the camera back"), "the shelf")
	equal(_held(), null, "in hand after putting the camera back")
	var tank := await _enter("CameraTank") as LullCameraTank
	check(lights.is_dark(), "the darkroom is not dark")
	await _stand(Vector3(0, 0, 0.85), tank)
	await use(tank.get(&"_handle"), "the tank")
	equal(album.bathing.size(), 2, "plates in the tank")
	await wait_until(func() -> bool: return album.negatives.size() == 2, LullCameraAlbum.BATH + 2.0, "the negatives")
	# A print, with the right light and the right time.
	var bench := await _enter("CameraBench") as LullCameraEnlarger
	var station := await _start(bench, Vector3(-0.05, 0, 0.95))
	await press(&"right")
	equal(bench.which, 1, "negative")
	Input.action_press(&"fire")
	await wait_until(func() -> bool: return bench.light >= LullCameraEnlarger.RIGHT_LIGHT, 5.0, "the light")
	Input.action_release(&"fire")
	await wait_until(func() -> bool: return bench.step == LullCameraEnlarger.Step.DEVELOP, 2.0, "the developer")
	await wait_until(func() -> bool: return bench.bath > 0.98, 20.0, "the picture to come up")
	await press(&"right")
	equal(bench.step, LullCameraEnlarger.Step.STOP, "after developing")
	bench.restore(JSON.parse_string(JSON.stringify(bench.capture())))
	equal(bench.step, LullCameraEnlarger.Step.STOP, "tray after a save")
	await wait_until(func() -> bool: return not bench.get(&"_busy"), 2.0, "the tongs")
	await press(&"right")
	equal(bench.step, LullCameraEnlarger.Step.FIX, "after stopping")
	await wait_until(func() -> bool: return bench.fixing > LullCameraEnlarger.FIXED, 8.0, "the fixer")
	var look := bench.result()
	check(absf(look.dark) < 0.4 and float(look.pale) < 0.1 and float(look.stain) < 0.1, "a careful print came out %s" % look)
	await press(&"right")
	await wait_until(func() -> bool: return not station.in_use() and not album.in_hand().is_empty(), 3.0, "the print")
	var print_ := album.in_hand()
	# The line, the table and the wall.
	var line := await _enter("CameraLine") as LullCameraLine
	await _hang(line, 2, Vector3(0, -2.0, 0.95))
	await wait_until(func() -> bool: return not bool(print_.wet), LullCameraLine.DRY_SECONDS + 3.0, "the print to dry")
	await use((line.get(&"_handles") as Array)[2], "the print on the line")
	equal(album.in_hand(), print_, "print in hand")
	var table := await _enter("CameraFinishing") as LullCameraFinishing
	await _stand(Vector3(-0.4, 0, 0.85), table)
	await use(_handle(table, "Trim"), "the trimmer")
	await wait_until(func() -> bool: return bool(print_.trimmed) and album.in_hand() == print_, 5.0, "the trimmed print")
	await use(_handle(table, "Tone"), "the bottles")
	await wait_until(func() -> bool: return int(print_.get("tone", 0)) == 1 and album.in_hand() == print_, 4.0, "the toned print")
	await _stand(Vector3(0.4, 0, 0.85), table)
	await use(_handle(table, "Set a print"), "the folder press")
	await wait_until(func() -> bool: return bool(print_.folder) and album.in_hand() == print_, 5.0, "the folder")
	_held().on_use.call(game.player)
	await physics_frames(40)
	_held().on_use.call(game.player)
	var wall := await _enter("CameraWall") as LullCameraWall
	await _hang(wall, 4, Vector3(0, -1.72, 1.35))
	album.restore(JSON.parse_string(JSON.stringify(album.capture())))
	equal(album.at("wall:4").get("folder"), true, "the print on the wall after a save")


## Presses the shutter with the keyboard, and waits for the next plate to be ready.
func press_shutter(camera: LullCameraPress) -> void:
	await press(&"fire")
	await wait_until(func() -> bool: return not camera.get(&"_busy"), 4.0, "the next plate")


func test_jazz_camera_white_light_ruins_things() -> void:
	var album := await _enter("CameraBasket") as LullCameraAlbum
	var lights := await _enter("CameraLights") as LullCameraLights
	var bench := await _enter("CameraBench") as LullCameraEnlarger
	var blind := await _enter("CameraBlackout") as LullCameraBlackout
	var picture := LullCameraExposure._blank()
	album.add_plate(picture, "The hall")
	album.bathe(true)
	await _stand(Vector3(0, -1.3, 0.8), lights)
	await use(_handle(lights, "White light"), "the white switch")
	check(lights.white and not lights.is_dark(), "the white light is off")
	equal(album.bathing.size(), 0, "plates left in the tank")
	equal(album.negatives.size(), 0, "negatives from a ruined plate")
	album.add_plate(picture, "The hall")
	equal(album.bathe(false), 1, "plates put in the tank in white light")
	equal(album.bathing.size(), 0, "plates that lived")
	await use(_handle(lights, "White light"), "the white switch")
	check(lights.is_dark(), "it is still light")
	# The window counts too.
	album.negatives.append(album.add_plate(picture, "The hall"))
	album.plates.clear()
	bench.light = 3.0
	bench.to_tray()
	await physics_frames(70)
	await _stand(Vector3(0, 0, 1.0), blind)
	await use(_handle(blind, "Raise"), "the blind")
	check(blind.is_up and not lights.is_dark(), "the blind did not go up")
	equal(bench.fog, 1.0, "fog on the paper")
	blind.restore(blind.capture())
	check(blind.is_up, "the blind after a save")
	blind.pull(false, true)
	lights.restore(JSON.parse_string(JSON.stringify(lights.capture())))
	check(lights.is_dark(), "dark again")


func test_jazz_camera_portraits() -> void:
	var album := await _enter("CameraBasket") as LullCameraAlbum
	var portrait := await _enter("CameraPortrait") as LullCameraStudio
	var drop := await _enter("CameraBackdrop") as LullCameraBackdrop
	await _start(portrait, Vector3(0, 0, 0.95))
	await press(&"right")
	equal(drop.scene, 1, "scene")
	portrait.focus = LullCameraStudio.SHARP
	await press(&"fire")
	await wait_until(func() -> bool: return album.plates.size() == 1, 3.0, "the portrait")
	await press(&"leave")
	# From the moon, with the bulb on its long hose.
	var moon := await _enter("CameraMoon")
	await _stand(Vector3(0.22, 0, 1.0), moon)
	(moon.get_node(^"Seat1") as Interactable).use(game.player)
	await physics_frames(40)
	check(game.player.seat != null, "nobody sits on the moon")
	check(not portrait.sitters(game.player).is_empty(), "nobody in the picture")
	var bulb := _handle(portrait, "Squeeze")
	var way := (bulb.global_position - game.player.camera.global_position).normalized()
	game.player.yaw = atan2(-way.x, -way.z)
	game.player.pitch = asin(way.y)
	await settle()
	equal(game.player.target, bulb, "looking at the far bulb")
	await press(&"interact")
	await wait_until(func() -> bool: return album.plates.size() == 2, 4.0, "the second portrait")
	portrait.restore(JSON.parse_string(JSON.stringify(portrait.capture())))
	equal(portrait.portraits, 2, "portraits after a save")
	drop.restore(JSON.parse_string(JSON.stringify(drop.capture())))
	equal(drop.scene, 1, "scene after a save")
	game.player.stand()
	await physics_frames(5)


func test_jazz_camera_small_things() -> void:
	var trunk := await _enter("CameraTrunk") as LullCameraTrunk
	await _stand(Vector3(0, 0, 0.95), trunk)
	await use(_handle(trunk, "Open"), "the trunk")
	await physics_frames(50)
	await use(_handle(trunk, "Take the ukulele"), "the ukulele")
	check(Hands.has(game.player, "lull_ukulele"), "no ukulele")
	_held().on_use.call(game.player)
	await use(_handle(trunk, "Put it back"), "the trunk's tray")
	equal(_held(), null, "in hand")
	var folders := await _enter("CameraCustomers") as LullCameraCustomers
	await _stand(Vector3(0, 0, 1.3), folders)
	await use(_handle(folders, "Folder: Ivy"), "a folder")
	check(Hands.has(game.player, "lull_customer"), "no folder")
	_held().on_use.call(game.player)
	await physics_frames(40)
	_held().on_use.call(game.player)
	await use(_handle(folders, "Put the folder"), "the pigeonholes")
	equal(_held(), null, "in hand")
	var tray := await _enter("CameraTray") as LullCameraTray
	await _stand(Vector3(0.1, -1.95, 1.35), tray)
	await use(_handle(tray, "Take the tray"), "the tray")
	check(tray.away, "the tray is still there")
	await _stand(Vector3(-12, 0, 7.2))
	tray.set(&"_since", LullCameraTray.PATIENCE + 1.0)
	_held().on_use.call(game.player)
	equal(tray.sold, 1, "sold")
	tray.restore(JSON.parse_string(JSON.stringify(tray.capture())))
	Hands.of(game.player).discard()
	await physics_frames(5)
	check(not tray.away, "the tray is not back")
	var lamp := await _enter("CameraLamp2") as LullCameraStudioLamp
	await _stand(Vector3(-0.2, 0, -0.95), lamp)
	await use(_handle(lamp, "Turn on"), "the lamp")
	check(lamp.on, "the lamp is off")


func test_jazz_camera_telephone() -> void:
	var phone := await _enter("CameraPhone") as LullCameraPhone
	var station := await _start(phone, Vector3(0, -0.76, 0.95))
	phone.call_number(3)
	await wait_until(func() -> bool: return (phone.get(&"_voice") as Voice).is_speaking(), 6.0, "the time")
	await physics_frames(30)
	await press(&"leave")
	await wait_until(func() -> bool: return not station.in_use(), 2.0, "hanging up")


## Everybody in a picture is on the ground or a seat, clear of walls, and gone after it.
func test_jazz_camera_crowd() -> void:
	var press := await _enter("CameraPress") as LullCameraPress
	var crowd := (press.get(&"_exposure") as LullCameraExposure).crowd
	crowd.look_around(press)
	check(crowd.spots.size() > LullCameraCrowd.STANDING.size() - 1, "only %d places" % crowd.spots.size())
	var eye := game.floors.floor_root.global_transform * Transform3D(Basis.looking_at(Vector3(14, -0.7, 3.4)), Vector3(-13.5, 1.62, 7.2))
	var wide := 2.0 * atan(tan(deg_to_rad(LullCameraPress.FIELD / 2.0)) * LullCameraExposure.SHAPE)
	var seen := crowd.in_view(eye, deg_to_rad(LullCameraPress.FIELD), wide)
	check(seen.size() > 3, "only %d could be seen in the hall" % seen.size())
	check(LullCameraCrowd.COMING.max() <= 2 and LullCameraCrowd.COMING.count(0) >= LullCameraCrowd.COMING.size() * 0.6, "too many people")
	crowd.bring(seen.slice(0, 2))
	check(crowd.count() > 0, "nobody came")
	crowd.clear()
	equal(crowd.count(), 0, "people still there")
