class_name TvVideoWall
extends Prop
## The bank of picture tubes. The cabinet and frames are the prop's boxes. This
## adds the pictures, names and tally lamps. Looking at a small one and using it
## lines it up.

const TUBES := &"tv_wall_tubes"
const FRONT := 0.512
## Source, name, middle, width.
const PICTURES: Array[Array] = [
	[&"preview", "PREVIEW", Vector2(-0.92, 2.25), 1.6], [&"program", "PROGRAM", Vector2(0.92, 2.25), 1.6],
	[&"vtr", "TAPE", Vector2(-2.2, 2.51), 0.72], [&"dish", "DISH", Vector2(-2.2, 1.95), 0.72],
	[&"slate", "SLATE", Vector2(2.2, 2.51), 0.72], [&"weather", "MAP", Vector2(2.2, 1.95), 0.72],
	[&"card", "CARD", Vector2(-3.02, 2.51), 0.72],
	[&"cam1", "CAMERA 1", Vector2(-2.5, 1.3), 0.8], [&"cam2", "CAMERA 2", Vector2(-1.5, 1.3), 0.8],
	[&"cam3", "CAMERA 3", Vector2(-0.5, 1.3), 0.8], [&"cam4", "CAMERA 4", Vector2(0.5, 1.3), 0.8],
	[&"cam5", "CAMERA 5", Vector2(1.5, 1.3), 0.8], [&"cam6", "CAMERA 6", Vector2(2.5, 1.3), 0.8],
]

var net: TvNet

var _tallies: Dictionary[StringName, MeshInstance3D] = {}
var _screens: Array[TvScreen] = []
var _clock_hand: Node3D


func _ready() -> void:
	net = TvNet.of(self)
	for picture: Array in PICTURES:
		var id: StringName = picture[0]
		var middle: Vector2 = picture[2]
		var size := Vector2(picture[3], float(picture[3]) * 9.0 / 16.0)
		var screen := TvScreen.make(id, size)
		screen.name = "Tube_" + String(id)
		screen.position = Vector3(middle.x, middle.y, FRONT)
		screen.add_to_group(TUBES)
		add_child(screen)
		_screens.append(screen)
		var big := size.x > 1.0
		var low := middle.y - size.y / 2.0 - (0.048 if big else 0.04)
		var label := words(picture[1], 0.062 if big else 0.046, Vector3(middle.x, low, FRONT + 0.0265), Color("#e2d8c2"), "sign")
		label.visibility_range_end = 14.0
		_tallies[id] = ball(0.026 if big else 0.017, Vector3(middle.x - size.x / 2.0 + 0.04, low, FRONT + 0.0255), "#2a2c31 r0.3")
		if id not in [&"program", &"preview"]:
			var use := handle("Line up " + net.title(id).to_lower() if net.has(id) else "Line up this picture",
					Vector3(size.x, size.y, 0.06), Vector3(middle.x, middle.y, FRONT), func(_player: Player) -> void:
				sound("click", Vector3(middle.x, middle.y, FRONT), -10.0)
				net.choose_preview(id))
			use.name = "Pick_" + String(id)
			use.prompt = "Line up " + String(picture[1]).to_lower()
	_make_clock(Vector3(3.02, 2.45, FRONT))
	net.program_changed.connect(refresh)
	net.preview_changed.connect(refresh)
	refresh.call_deferred()
	await get_tree().process_frame
	await get_tree().process_frame
	for screen: TvScreen in _screens: # Sources that were plugged in after the wall.
		screen.source = screen.source


func refresh() -> void:
	for id: StringName in _tallies:
		var paint := "#2a2c31 r0.3"
		if id == net.program or id == &"program":
			paint = "#ff3a24 g3"
		elif id == net.preview or id == &"preview":
			paint = "#4cff7a g2"
		_tallies[id].material_override = Blocks.material(paint)


func _make_clock(at: Vector3) -> void:
	var dial := pivot(at)
	for i: int in 60:
		var arm := pivot(Vector3.ZERO, dial)
		arm.rotation.z = i * TAU / 60.0
		if i % 5 == 0:
			box(Vector3(0.012, 0.04, 0.002), Vector3(0, 0.185, 0.006), "#e2d8c2 r0.4", arm)
	for hand: Array in [[5.983 / 12.0, 0.11, 0.016, "#e2d8c2 r0.4"], [59.0 / 60.0, 0.165, 0.011, "#e2d8c2 r0.4"]]:
		var arm := pivot(Vector3(0, 0, 0.008), dial)
		arm.rotation.z = -TAU * float(hand[0])
		box(Vector3(hand[2], hand[1], 0.003), Vector3(0, float(hand[1]) / 2.0 - 0.015, 0), hand[3], arm)
	_clock_hand = pivot(Vector3(0, 0, 0.012), dial)
	box(Vector3(0.004, 0.2, 0.002), Vector3(0, 0.07, 0), "#e07a2c g0.6", _clock_hand)
	ball(0.012, Vector3(0, 0, 0.012), "#e07a2c r0.4", dial)


func _process(_delta: float) -> void:
	_clock_hand.rotation.z = -TAU * TvSlate.seconds() / 60.0
