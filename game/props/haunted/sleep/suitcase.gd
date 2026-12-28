extends HauntedSleep
## A packed suitcase, left in the guest room.

const SIZE := Vector3(0.62, 0.17, 0.4)
const SHIRT: Array[String] = ["A white shirt, newly ironed. Size 15½."]

var _looks := 0


func _ready() -> void:
	remember()
	var body := pivot(Vector3.ZERO)
	const HIDE := "#4a2c1c r0.55"
	var deep := SIZE.y * 0.68
	box(Vector3(SIZE.x, 0.012, SIZE.z), Vector3(0, 0.006, 0), HIDE, body)
	for side: float in [-1.0, 1.0]:
		box(Vector3(SIZE.x, deep, 0.012), Vector3(0, deep / 2.0, side * (SIZE.z / 2.0 - 0.006)), HIDE, body)
		box(Vector3(0.012, deep, SIZE.z), Vector3(side * (SIZE.x / 2.0 - 0.006), deep / 2.0, 0), HIDE, body)
		box(Vector3(0.035, deep, 0.004), Vector3(side * 0.18, deep / 2.0, SIZE.z / 2.0 + 0.002), "#2a180e r0.6", body)
		box(Vector3(0.03, 0.03, 0.01), Vector3(side * 0.18, deep - 0.012, SIZE.z / 2.0 + 0.006), "haunted_brass", body)
		for end: float in [-1.0, 1.0]:
			rounded(Vector3(0.05, 0.05, 0.05), 0.014, Vector3(side * (SIZE.x / 2.0 - 0.021), 0.023, end * (SIZE.z / 2.0 - 0.021)), "#2a180e r0.6", body)
	var front := SIZE.z / 2.0 + 0.001
	for x: float in [-0.31, 0.31]:
		for z: float in [-0.2, 0.2]:
			tube([Vector3(x, 0.004, z), Vector3(x, deep, z)] as Array[Vector3], 0.005, "#6e4830 r0.5", body)
	for y: float in [0.018, deep - 0.012]:
		for i: int in 30:
			box(Vector3(0.008, 0.0022, 0.0012), Vector3(-0.29 + i * 0.02, y, front), "#c8ae80 r0.9", body)
	for label: Array in [[-0.255, 0.066, -0.12, "#a84838 r0.8"], [0.255, 0.05, 0.14, "#d8c060 r0.8"], [-0.07, 0.038, 0.06, "#4a7080 r0.8"]]:
		var stuck := box(Vector3(0.07, 0.045, 0.0016), Vector3(label[0], label[1], front), label[3], body)
		stuck.rotation.z = label[2]
		var band := box(Vector3(0.05, 0.007, 0.0018), Vector3(label[0], label[1], front + 0.0004), "#efe6cc r0.9", body)
		band.rotation.z = label[2]
	box(Vector3(SIZE.x - 0.03, 0.003, SIZE.z - 0.03), Vector3(0, 0.014, 0), "#7a6a58 r1", body)
	tube([Vector3(-0.07, 0.07, SIZE.z / 2.0), Vector3(-0.055, 0.075, SIZE.z / 2.0 + 0.035), Vector3(0.055, 0.075, SIZE.z / 2.0 + 0.035), Vector3(0.07, 0.07, SIZE.z / 2.0)] as Array[Vector3], 0.009, "#2a180e r0.6", body)
	# Everything folded: two shirts, socks, a book, a toothbrush.
	rounded(Vector3(0.27, 0.05, 0.32), 0.016, Vector3(-0.14, 0.042, 0), "#cfc8b8 r0.95", body)
	rounded(Vector3(0.25, 0.035, 0.3), 0.014, Vector3(-0.14, 0.083, 0), "#5a6472 r0.95", body)
	box(Vector3(0.07, 0.004, 0.09), Vector3(-0.14, 0.102, -0.08), "#e6e0d0 r0.95", body)
	for i: int in 3:
		part(HauntedShapes.sphere(Vector3(0.085, 0.07, 0.085), Blocks.material(["#2a2a30 r1", "#4a3030 r1", "#2c3a34 r1"][i]), 12), Vector3(0.09 + 0.09 * i, 0.05, 0.12), body)
	rounded(Vector3(0.13, 0.03, 0.19), 0.004, Vector3(0.11, 0.032, -0.06), "book_green", body)
	tube([Vector3(0.21, 0.025, -0.14), Vector3(0.215, 0.025, 0.02)] as Array[Vector3], 0.004, "haunted_bone", body)
	fuse(body)
	var slip := box(Vector3(0.13, 0.002, 0.07), Vector3(0.12, 0.05, -0.06), "#d8c69a r0.9")
	slip.rotation.y = 0.3
	var hinge := pivot(Vector3(0, deep, -SIZE.z / 2.0))
	var more := SIZE.y - deep
	box(Vector3(SIZE.x, 0.012, SIZE.z), Vector3(0, more - 0.006, SIZE.z / 2.0), HIDE, hinge)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.012, more, SIZE.z), Vector3(side * (SIZE.x / 2.0 - 0.006), more / 2.0, SIZE.z / 2.0), HIDE, hinge)
		box(Vector3(SIZE.x, more, 0.012), Vector3(0, more / 2.0, SIZE.z / 2.0 + side * (SIZE.z / 2.0 - 0.006)), HIDE, hinge)
		box(Vector3(0.035, 0.004, SIZE.z + 0.004), Vector3(side * 0.18, more + 0.001, SIZE.z / 2.0), "#2a180e r0.6", hinge)
	fuse(hinge)
	var inside: Array[Interactable] = [
		handle("Look at the shirt", Vector3(0.27, 0.08, 0.32), Vector3(-0.14, 0.1, 0), func(_player: Player) -> void:
			say_next(SHIRT, _looks)
			_looks += 1),
		handle("Read the ticket", Vector3(0.2, 0.08, 0.14), Vector3(0.12, 0.07, -0.06), func(player: Player) -> void: read(player, "ticket", Vector3(0.12, 0.07, -0.06))),
	]
	handle("Read the tag", Vector3(0.24, 0.1, 0.08), Vector3(0, 0.06, SIZE.z / 2.0 + 0.04), func(_player: Player) -> void:
		Captions.say(self, "The tag reads: Hold for collection."))
	var tag := box(Vector3(0.085, 0.05, 0.002), Vector3(0.1, 0.04, SIZE.z / 2.0 + 0.012), "#e0d0a4 r0.9")
	tag.rotation.z = -0.15
	var lid := Moving.new()
	lid.node = hinge
	lid.property = ^"rotation:x"
	lid.open_at = -1.8
	lid.title = "the suitcase"
	lid.open_sound = "hotel_case"
	lid.shut_sound = "hotel_case"
	lid.handle = handle("", Vector3(SIZE.x, 0.07, SIZE.z), Vector3(0, 0.03, SIZE.z / 2.0), func(_player: Player) -> void: move(lid, not lid.is_open), hinge)
	lid.changed = func(now: bool, _instant: bool) -> void:
		for one: Interactable in inside:
			allow(one, now)
	moving.append(lid)
	move(lid, false, true)
