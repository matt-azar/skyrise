extends TestSuite
## Temporary: pictures of cooking.

func call_fail(_m: String) -> void: pass

func fail(m: String) -> void: print("FAIL ", m)
func keep(_p: String) -> void: pass

func _ready() -> void:
	runner = self
	await get_tree().process_frame
	await start_game()
	await game.floors.load_floor(44)
	game.elevator.place_at(44)
	var root := game.floors.floor_root.get_node(^"Generated/Props")
	(root.get_node(^"KitchenTable") as LullKitchenTable).restore({"basket": true, "in": ["flour", "eggs", "milk", "butter"], "mixed": 0.1, "ladles": 4, "board": ["onion", "potato", "tomato"], "chops": 4})
	var stove := root.get_node(^"KitchenRange") as LullKitchenRange
	stove.restore({"lit": [true, true, true, true, true, true], "oven": true, "open": true, "baked": 0.9, "biscuits": 5, "pans": [
		{"heat": 1.0, "state": {"open": true, "over": false, "waffle": {"sides": [0.3, 0.3], "mixed": 1.0}}},
		{"heat": 1.0, "state": {"pieces": [{"kind": "dark", "sides": [0.6, 0.3], "over": true}, {"kind": "white", "sides": [0.3, 0.1], "over": false}, {"kind": "dark", "sides": [0.2, 0.7], "over": false}]}},
		{"heat": 1.0, "state": {"id": "eggs", "count": 2, "done": 0.5}}, {"heat": 1.0, "state": {"done": 1.0}}, {"heat": 1.0, "state": {"brewed": 1.0}}, {"heat": 1.0, "state": {"warm": 1.0}}]})
	var full := {"foods": [{"id": "waffle", "done": 1.0, "top": 1.0, "under": 1.0, "mixed": 1.0}, {"id": "chicken", "kind": "dark", "done": 1.0, "top": 1.0, "under": 1.0}, {"id": "chicken", "kind": "white", "done": 1.0, "top": 1.0, "under": 1.0}], "butter": true, "syrup": 1.0}
	var other := {"foods": [{"id": "hash", "done": 1.0, "things": ["onion", "potato", "tomato"]}, {"id": "eggs", "done": 1.0}, {"id": "eggs", "done": 1.0}, {"id": "grits", "done": 1.0}, {"id": "biscuit", "done": 1.0}]}
	(root.get_node(^"KitchenCounter") as LullKitchenCounter).spot.set_state({"plate": full})
	(root.get_node(^"KitchenPass") as LullKitchenPass).spot.set_state({"plate": other})
	var dining := root.get_node(^"KitchenDining") as LullKitchenDining
	dining.spots[0].set_state({"plate": full, "cup": {"holds": "coffee", "level": 0.9}})
	dining.spots[1].set_state({"plate": {"foods": [{"id": "pie", "done": 1.0}]}})
	dining.spots[2].set_state({"plate": {"foods": [], "dirty": true}})
	(root.get_node(^"KitchenSink") as LullKitchenSink).restore({"pile": 6, "racked": 5, "grime": 0.7, "running": [true, false]})
	for node: Node in root.get_children():
		if node is LullKitchenCupboard:
			for i: int in (node as LullKitchenCupboard).open.size():
				(node as LullKitchenCupboard).swing(i, true, true)
	var camera := Camera3D.new()
	add_child(camera)
	camera.current = true
	camera.fov = 60.0
	game.player.process_mode = Node.PROCESS_MODE_DISABLED
	game.player.global_position = Vector3(-16.6, Building.elevation(44), 3.2)
	var total := 0
	for node: Node in root.get_children():
		if String(node.name).begins_with("Kitchen"):
			var here := 0
			for one: Node in node.find_children("*", "MeshInstance3D", true, false):
				var mesh := (one as MeshInstance3D).mesh
				if mesh != null and (one as MeshInstance3D).is_visible_in_tree():
					here += mesh.get_faces().size() / 3
			total += here
			if here > 5000:
				print("shot tris ", node.name, " ", here)
	print("shot total ", total)
	var began := Engine.get_process_frames()
	for view: Array in [["iron", -15.1, 1.55, -0.9, -90, -48], ["skillet", -15.0, 1.5, -0.4, -90, -50], ["pan", -15.0, 1.5, 0.12, -90, -50], ["counter", -14.75, 1.25, 1.27, -90, -50], ["bowl", -16.15, 1.6, 0.1, 90, -40], ["oven", -15.4, 1.5, -0.75, -90, -42], ["dirty", -18.9, 1.3, 3.56, 90, -50], ["sink", -18.7, 1.6, 0.6, 90, -35], ["pass", -17.3, 1.35, 4.95, 180, -50], ["fridge", -15.4, 1.5, -1.2, 0, -22], ["icebox", -16.4, 1.35, -1.9, 0, -25], ["wear", -15.6, 1.55, 4.2, -90, -18]]:
		if view[0] == "oven":
			stove.pans[0].set_state({"open": false})
		camera.global_position = Vector3(view[1], view[2] + Building.elevation(44), view[3])
		camera.rotation_degrees = Vector3(view[5], view[4], 0)
		for i: int in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("res://out/shots/look_%s.png" % view[0])
		print("shot ", view[0])
	OS.kill(OS.get_process_id())
