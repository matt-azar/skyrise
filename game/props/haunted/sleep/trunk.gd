extends HauntedSleep
## The blanket chest at the foot of the bed: letters in a ribbon, a veil, and
## moths, who had it to themselves for some time.

const SIZE := Vector3(1.05, 0.5, 0.5)

var _lid: Moving
var _moths_left := true


func _ready() -> void:
	remember()
	var inside: Array[Interactable] = []
	var bundle := pivot(Vector3(-0.28, 0.36, 0.02))
	bundle.rotation.y = 0.3
	for i: int in 6:
		rounded(Vector3(0.17, 0.007, 0.11), 0.002, Vector3(0.004 * sin(i * 2.0), 0.004 + 0.0075 * i, 0.003 * cos(i * 3.0)), "#d9cba8 r0.9" if i % 2 else "#cdbd97 r0.9", bundle)
	box(Vector3(0.014, 0.05, 0.114), Vector3(0, 0.024, 0), "haunted_velvet_plum", bundle)
	box(Vector3(0.174, 0.05, 0.014), Vector3(0, 0.0242, 0), "haunted_velvet_plum", bundle)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(0, 0.05, 0), Vector3(side * 0.02, 0.07, 0.008), Vector3(side * 0.045, 0.062, 0), Vector3(side * 0.02, 0.05, -0.006), Vector3(0, 0.05, 0)] as Array[Vector3], 0.004, "haunted_velvet_plum", bundle)
	fuse(bundle)
	inside.append(handle("Untie the letters", Vector3(0.22, 0.09, 0.16), Vector3(-0.28, 0.4, 0.02), func(player: Player) -> void:
		sound("page", Vector3(0, 0.4, 0), -8.0)
		read(player, "ribbon", Vector3(-0.28, 0.42, 0.02))))
	var veil := HauntedMourningVeil.new()
	veil.name = "Veil"
	veil.position = Vector3(0.12, 0.34, 0.03)
	add_child(veil)
	for node: Node in veil.find_children("*", "Interactable", true, false):
		inside.append(node as Interactable)
	var flock := moths(Vector3(0, 0.45, 0.1), 16)
	var hinge := pivot(Vector3(0, SIZE.y, -SIZE.z / 2.0 + 0.01))
	rounded(Vector3(SIZE.x + 0.03, 0.05, SIZE.z + 0.02), 0.012, Vector3(0, 0.025, SIZE.z / 2.0), "haunted_wood", hinge)
	rounded(Vector3(SIZE.x - 0.08, 0.03, SIZE.z - 0.08), 0.012, Vector3(0, 0.06, SIZE.z / 2.0), "haunted_wood", hinge)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.04, 0.055, SIZE.z + 0.026), Vector3(side * 0.36, 0.0255, SIZE.z / 2.0), "haunted_iron", hinge)
	fuse(hinge)
	_lid = Moving.new()
	_lid.node = hinge
	_lid.property = ^"rotation:x"
	_lid.open_at = -1.35
	_lid.title = "the blanket chest"
	_lid.open_sound = "creak"
	_lid.shut_sound = "thud"
	_lid.seconds = 0.9
	_lid.handle = handle("", Vector3(SIZE.x, 0.1, SIZE.z + 0.06), Vector3(0, 0.04, SIZE.z / 2.0), func(_player: Player) -> void: move(_lid, not _lid.is_open), hinge)
	_lid.changed = func(now: bool, instant: bool) -> void:
		for one: Interactable in inside:
			allow(one, now)
		if now and not instant and _moths_left:
			_moths_left = false
			flock.restart()
			sound(A + "moths", Vector3(0, 0.6, 0), -6.0)
			Captions.say(self, "Moths. They seem embarrassed.")
	moving.append(_lid)
	move(_lid, false, true)
