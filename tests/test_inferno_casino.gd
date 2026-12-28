extends "res://tests/test_inferno.gd"
## B13 of the new Inferno, the casino under coins: both ways round the shaft, and its slot machines.


func parts(_test: String) -> Array[String]:
	return []


func test_inferno_is_walked_down(_from := "") -> void:
	pass # Only in the parent.


func test_the_casino() -> void:
	await start_inferno(-13)
	var player := game.player
	var high := Building.elevation(-13) + 0.05
	player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
	await physics_frames(5)
	if await walk_by([Vector2(-9.6, FOOT), Vector2(-9.6, 24.6), Vector2(5.85, 24.6), Vector2(5.85, 22.6)]):
		player.place(Vector3(-5.85, high, FOOT), 0.0, 0.0)
		await physics_frames(5)
		await walk_by([Vector2(-9.0, FOOT), Vector2(-9.0, 4.6), Vector2(9.2, 4.6), Vector2(9.2, 24.6), Vector2(5.85, 24.6), Vector2(5.85, 22.6)])
	# Into the strongroom through its round door, and out again.
	player.place(Vector3(-13, high, 4.4), 0.0, 0.0)
	await physics_frames(5)
	await walk_by([Vector2(-13, -0.6), Vector2(-13, 4.4)])
	check(absf(player.global_position.y - high) < 0.3, "not back on the floor before the vault")
	var slot := game.floors.floor_root.find_child("B13Slot1", true, false) as InfernoB13Slot
	check(slot != null, "no slot machine")
	if slot != null:
		var before := slot._reels[0].rotation.x
		slot.pull()
		await wait_until(func() -> bool: return not slot._busy, 8.0, "the reels")
		check(slot._reels[0].rotation.x > before + TAU, "the reels didn't run")
	var wheel := game.floors.floor_root.find_child("Wheel", true, false) as Node3D
	var turned := wheel.rotation.z
	await physics_frames(60)
	check(not is_equal_approx(turned, wheel.rotation.z), "the great wheel stands still")
	await end_inferno()
