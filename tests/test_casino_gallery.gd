extends CasinoSuite
## The tosser on the gallery of 62 and its turning table below.


func test_casino_gallery_a_good_aim_pays() -> void:
	var tosser := await enter("GalleryTosser") as CasinoGalleryTosser
	var table := await enter("GalleryOrbit") as CasinoGalleryOrbit
	game.player.place(tosser.to_global(Vector3(0, 0.02, 0.75)), 0.0, 0.0)
	await physics_frames(3)
	await use(tosser._station, "the tosser")
	equal(game.player.station, tosser._station, "station in use")
	await wait_until(table.is_physics_processing, 3.0, "the table to turn")
	var had := Casino.chips(tosser)
	var won: Array[int] = []
	table.landed.connect(func(pays: int) -> void: won.append(pays))
	for dish: int in [0, 1, 4]:
		await wait_until(func() -> bool: return _aim_at(tosser, table, dish) and tosser._wait <= 0.0, 12.0, "dish %d to come round" % dish)
		await press(&"fire")
		var count := won.size()
		await wait_until(func() -> bool: return won.size() > count, 4.0, "the chip to land")
		equal(won[-1], CasinoGalleryOrbit.DISHES[dish][3], "what dish %d pays" % dish)
		equal(table.caught[dish], 1, "chips in dish %d" % dish)
	equal(Casino.chips(tosser), had - 15 + 15 + 25 + 50, "chips")
	equal(tosser.best, 3, "best run")
	# One beside the table is lost.
	tosser.way = Vector2(0.8, -0.2)
	tosser._point()
	await wait_until(func() -> bool: return tosser._wait <= 0.0, 2.0, "the next chip")
	await press(&"fire")
	await wait_until(func() -> bool: return won.size() > 3, 8.0, "the chip to stop")
	equal(won[-1], 0, "what the floor pays")
	equal(tosser.run, 0, "the run")
	await press(&"leave")
	var kept: Dictionary = JSON.parse_string(JSON.stringify(tosser.capture()))
	var dishes: Dictionary = JSON.parse_string(JSON.stringify(table.capture()))
	tosser.restore({"best": 0})
	table.restore({"caught": [0, 0, 0, 0, 0, 0]})
	tosser.restore(kept)
	table.restore(dishes)
	equal(tosser.best, 3, "best run after a save")
	equal(table.caught, [1, 1, 0, 0, 1, 0] as Array[int], "dishes after a save")


## Turns the chute to where the dish will be. True once that is possible.
func _aim_at(tosser: CasinoGalleryTosser, table: CasinoGalleryOrbit, dish: int) -> bool:
	for step: int in 40:
		var now := tosser.aim()
		var spot: Vector3 = now[0]
		var want := table.dish_place(dish, float(now[1]) + 1.0 / 60.0)
		var from := tosser.to_global(CasinoGalleryTosser.MOUNT)
		var a := Vector2(spot.x - from.x, spot.z - from.z)
		var b := Vector2(want.x - from.x, want.z - from.z)
		tosser._turn(Vector2(a.angle_to(b), (a.length() - b.length()) * 0.25))
		if Vector2(spot.x - want.x, spot.z - want.z).length() < 0.02:
			return true
	return false
