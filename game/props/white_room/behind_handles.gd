extends Prop
## A board of door handles to try. Each moves in its own way.

const TRY: Array[Array] = [
	["Knob", "ROUND", "It turns. It goes on turning."],
	["Lever", "LONG", "It goes down and comes back up. Like a nod."],
	["Ring", "RING", "It has to be lifted first. It is very formal."],
	["Pull", "PULL", "It does not turn. It has been waiting for someone to notice."],
	["Two", "FOR TWO", "One for each hand. They had not decided how many."],
	["Small", "SMALL", "For the last person of the day, when the hand is tired."],
	["Warm", "WARM", "It is warm, as if someone had just let go of it."],
	["Ask", "ASKS FIRST", "Somewhere on this floor, a door opens and shuts."],
]
const COLUMNS := 4

var _busy: Array[bool] = []


func _ready() -> void:
	for i: int in TRY.size():
		_busy.append(false)
		var at := Vector3((i % COLUMNS - 1.5) * 0.36, 1.62 - i / COLUMNS * 0.5, 0.03)
		cylinder(0.05, 0.012, at + Vector3(0, 0, 0.004), WhiteRoomKit.PALE).rotation.x = PI / 2.0
		var turning := pivot(at)
		_shape(i, turning)
		words(TRY[i][1], 0.034, at + Vector3(0, -0.17, -0.008), Color("c9d3d6"), "sign_light").visibility_range_end = 6.0
		handle("Try it", Vector3(0.32, 0.3, 0.16), at + Vector3(0, 0, 0.05), func(_player: Player) -> void: _try(i, turning)).name = TRY[i][0]


func _shape(i: int, on: Node3D) -> void:
	var gold := WhiteRoomKit.GOLD
	var steel := "#b9c2c6 r0.3 m0.7"
	match i:
		0, 6:
			lathe([Vector2(0.014, 0), Vector2(0.014, 0.03), Vector2(0.034, 0.045), Vector2(0.036, 0.062), Vector2(0.02, 0.075), Vector2(0, 0.076)], Vector3.ZERO, gold if i == 0 else "#b07050 r0.4 m0.8", on).rotation.x = PI / 2.0
			box(Vector3(0.004, 0.03, 0.002), Vector3(0, 0, 0.077), WhiteRoomKit.DARK, on)
		1:
			tube([Vector3.ZERO, Vector3(0, 0, 0.055), Vector3(0.03, 0, 0.06), Vector3(0.16, 0, 0.06)], 0.011, steel, on)
		2:
			var loop_path: Array[Vector3] = []
			for k: int in 19:
				loop_path.append(Vector3(sin(TAU * k / 18.0) * 0.05, -0.05 + cos(TAU * k / 18.0) * 0.05, 0.03))
			tube(loop_path, 0.008, gold, on)
			ball(0.018, Vector3(0, 0, 0.026), gold, on)
		3:
			tube([Vector3(0, -0.09, 0), Vector3(0, -0.09, 0.055), Vector3(0, 0.09, 0.055), Vector3(0, 0.09, 0)], 0.011, steel, on)
		4:
			for side: float in [-1.0, 1.0]:
				tube([Vector3.ZERO, Vector3(side * 0.02, 0, 0.055), Vector3(side * 0.13, 0.02, 0.06)], 0.011, gold, on)
		5:
			ball(0.011, Vector3(0, 0, 0.022), gold, on)
			cylinder(0.005, 0.02, Vector3(0, 0, 0.01), gold, on).rotation.x = PI / 2.0
		_:
			tube([Vector3.ZERO, Vector3(0, 0, 0.05), Vector3(-0.02, -0.03, 0.06), Vector3(-0.08, -0.05, 0.06), Vector3(-0.13, -0.02, 0.06)], 0.012, gold, on)


func _try(i: int, turning: Node3D) -> void:
	if _busy[i]:
		return
	_busy[i] = true
	sound("door_open" if i in [0, 1, 4] else "click", turning.position, -20.0, 1.0 + i * 0.07)
	Captions.say(self, TRY[i][2], 4.0)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	match i:
		2:
			move.tween_property(turning, "rotation:x", -1.1, 0.4)
			move.tween_property(turning, "rotation:x", 0.0, 0.25)
		3, 5:
			move.tween_property(turning, "position:z", 0.06, 0.25)
			move.tween_property(turning, "position:z", 0.03, 0.3)
		0:
			move.tween_property(turning, "rotation:z", -TAU * 2.0, 2.2)
			move.tween_callback(func() -> void: turning.rotation.z = 0.0)
		_:
			move.tween_property(turning, "rotation:z", -0.6 if i != 7 else 0.6, 0.3)
			move.tween_interval(0.15)
			move.tween_property(turning, "rotation:z", 0.0, 0.3)
	await move.finished
	if i == 7:
		sound("door_open", Vector3(-9, 1.2, 4), -12.0, 0.9)
		await get_tree().create_timer(1.6, false).timeout
		sound("door_close", Vector3(-9, 1.2, 4), -12.0, 0.9)
	_busy[i] = false
