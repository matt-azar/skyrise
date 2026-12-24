class_name LullBackLockers
extends LullBackProp
## Six steel lockers in the band room. Five have names. The sixth is blank, until the board
## is full. All of them open, and what is inside can be handled.

const WIDE := 0.385
const DEEP := 0.44
const HIGH := 1.86
const NAMES: Array[String] = ["C. VANE", "SMOKE", "L. HATCH", "T. MARSH", "P. ODOM", ""]
const STEEL := "#5b6d5e r0.5 m0.35"
const INSIDE := "#46544a r0.7 m0.2"

var yours := false

var _doors: Array[LullBackOpener] = []
var _tape: Label3D
var _tape_back: MeshInstance3D
var _hand: Node3D
var _arm: Node3D
var _swinging := false
var _coat: Node3D


func _ready() -> void:
	remember()
	for i: int in NAMES.size():
		_build(i)
		await FloorManager.breathe(self)
	var home := club()
	if home == null:
		return
	home.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"back_full":
			home.when_unseen(self, _x(5) + Vector3(0, 1.6, 0.25), func() -> void: _yours(true)))
	var check_ := func() -> void: _yours(bool(home.memory.get("back_full", false)))
	home.restored.connect(check_)
	if home.is_restored:
		check_.call()


func _x(i: int) -> Vector3:
	return Vector3((i - 2.5) * WIDE, 0, 0)


func _build(i: int) -> void:
	var box_ := BowlingAssembly.new()
	var at := _x(i)
	for side: float in [-1.0, 1.0]:
		box_.box(Vector3(0.012, HIGH, DEEP), at + Vector3(side * (WIDE / 2.0 - 0.006), HIGH / 2.0 + 0.08, 0), STEEL)
	box_.box(Vector3(WIDE - 0.02, HIGH, 0.01), at + Vector3(0, HIGH / 2.0 + 0.08, -DEEP / 2.0 + 0.01), INSIDE)
	for y: float in [0.09, 1.56, HIGH + 0.075]:
		box_.box(Vector3(WIDE - 0.02, 0.012, DEEP - 0.01), at + Vector3(0, y, 0), INSIDE if y > 0.1 and y < 1.8 else STEEL)
	box_.box(Vector3(WIDE, 0.08, DEEP - 0.04), at + Vector3(0, 0.04, -0.01), "#2c332d r0.7")
	box_.tube([at + Vector3(-0.17, 1.5, 0), at + Vector3(0.17, 1.5, 0)], 0.008, "#9a9d98 r0.35 m0.8", 6)
	put(box_)
	var hinge := pivot(at + Vector3(-WIDE / 2.0 + 0.008, 0.09, DEEP / 2.0))
	var door := BowlingAssembly.new()
	var mid := WIDE / 2.0 - 0.008
	door.box(Vector3(WIDE - 0.02, HIGH - 0.02, 0.012), Vector3(mid, HIGH / 2.0, 0.006), STEEL)
	for edge: float in [0.012, WIDE - 0.03]:
		door.box(Vector3(0.014, HIGH - 0.04, 0.02), Vector3(edge, HIGH / 2.0, 0.004), STEEL)
	for row: int in 5: # Vents, pressed out of the sheet.
		for y: float in [HIGH - 0.2, 0.32]:
			door.box(Vector3(0.2, 0.007, 0.016), Vector3(mid, y - row * 0.026, 0.012), "#3f4c42 r0.6 m0.3", Vector3(28, 0, 0))
	door.rounded(Vector3(0.026, 0.12, 0.014), 0.006, Vector3(WIDE - 0.055, 0.98, 0.018), "#8f938e r0.35 m0.8")
	door.rounded(Vector3(0.018, 0.05, 0.028), 0.006, Vector3(WIDE - 0.055, 0.97, 0.03), "#8f938e r0.35 m0.8")
	put(door, hinge)
	if i < 5:
		_label(NAMES[i], hinge, Vector3(mid, HIGH - 0.42, 0.0135), i)
	else:
		_tape_back = box(Vector3(0.19, 0.042, 0.001), Vector3(mid, HIGH - 0.42, 0.0135), "#e6dabd r0.9", hinge)
		_tape = words("YOU", 0.036, Vector3(mid, HIGH - 0.421, 0.0146), Color("2a2f4a"), "hand", hinge)
	_doors.append(opener("Open the locker", "Close the locker", Vector3(WIDE - 0.03, HIGH - 0.06, 0.05), Vector3(mid, HIGH / 2.0, 0.01), hinge,
			func(t: float) -> void: hinge.rotation.y = -t * 1.95, ["school_locker_open", "school_locker_close"], 0.55))
	var inside := pivot(at + Vector3(0, 0.1, 0))
	inside.name = "Inside%d" % i
	call("_fill_%d" % i, inside)
	inside.visible = false
	for thing: Node in inside.find_children("*", "Interactable", true, false):
		(thing as Interactable).collision_layer = 0
	_doors[i].moved.connect(func(open: bool) -> void: # Shut away, they cost nothing and are out of reach.
		if open:
			inside.show()
		else:
			await after(0.6)
			if _doors[i].is_open:
				return
			inside.hide()
		for thing: Node in inside.find_children("*", "Interactable", true, false):
			(thing as Interactable).collision_layer = Interactable.LAYER if open else 0)


func _label(text: String, parent: Node3D, at: Vector3, i: int) -> void:
	var tape := box(Vector3(0.19, 0.042, 0.001), at, ["#e6dabd r0.9", "#dcd3b4 r0.9", "#ead9a8 r0.9"][i % 3], parent)
	tape.rotation.z = sin(i * 2.1) * 0.03
	var label := words(text, 0.03 if i != 2 else 0.036, at + Vector3(0, -0.001, 0.0011), Color("2a2620"), "typed" if i in [0, 4] else "hand", parent)
	label.rotation.z = tape.rotation.z


## Cornelius Vane: neat, and strict about one thing.
func _fill_0(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.prism(PackedVector2Array([Vector2(-0.055, 0), Vector2(0.055, 0), Vector2(0.026, 0.2), Vector2(-0.026, 0.2)]), 0.09, Vector3(-0.07, 1.475, 0), "#5a2f1c r0.3")
	made.box(Vector3(0.05, 0.13, 0.002), Vector3(-0.07, 1.565, 0.046), "#e6dabd r0.8")
	made.box(Vector3(0.12, 0.018, 0.17), Vector3(0.09, 1.484, 0.02), "#d8cfb6 r0.95")
	made.box(Vector3(0.11, 0.016, 0.16), Vector3(0.092, 1.501, 0.02), "#2a3a5c r0.8", Vector3(0, 7, 0))
	for i: int in 3: # Bow ties, squared up.
		for side: float in [-1.0, 1.0]:
			made.ball(Vector3(0.055, 0.03, 0.014), Vector3(-0.08 + i * 0.08 + side * 0.022, 1.32, 0.04), ["#0e0d10 r0.4", "#18203f r0.4", "#7a2430 r0.4"][i], Vector3(0, 0, side * 12), 8)
	put(made, on)
	_hang(on, "#23262f r0.9", 0.96)
	_arm = pivot(Vector3(-0.07, 1.49, 0.05), on)
	cylinder(0.0025, 0.16, Vector3(0, 0.08, 0), "#b8924e r0.32 m0.9", _arm)
	box(Vector3(0.022, 0.018, 0.008), Vector3(0, 0.11, 0), "#b8924e r0.32 m0.9", _arm)
	handle("Start the metronome", Vector3(0.12, 0.22, 0.12), Vector3(-0.07, 1.58, 0.02), func(_player: Player) -> void: _tick(), on)
	look("Look through the arrangements", Vector3(0.14, 0.08, 0.18), Vector3(0.09, 1.5, 0.03), ["Every tune the band plays, in every key but A. There are eleven folders.", "In the margin of “The Lull”: “Leave a bar for them to breathe.”"], on, "page")
	look("Straighten a bow tie", Vector3(0.24, 0.06, 0.06), Vector3(0, 1.32, 0.05), ["It was already straight."], on, "hotel_coat")


func _tick() -> void:
	if _swinging:
		return
	_swinging = true
	for i: int in 8: # Two bars, then it runs down.
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_arm, "rotation:z", 0.42 if i % 2 == 0 else -0.42, 0.5)
		await tween.finished
		sound("clock_tick", Vector3(_x(0).x, 1.6, 0), -4.0, 1.25)
	create_tween().tween_property(_arm, "rotation:z", 0.0, 0.3)
	say("Four, and four more, and it stops. It always stops there.")
	_swinging = false


## Smoke Ellery, tenor.
func _fill_1(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.04, 0), Vector2(0.042, 0.19), Vector2(0.03, 0.215), Vector2(0.03, 0.22), Vector2(0, 0.22)], Vector3(-0.09, 1.472, 0), "#3a5a52 r0.35 m0.4")
	made.lathe([Vector2(0.032, 0), Vector2(0.034, 0.05), Vector2(0, 0.056)], Vector3(-0.09, 1.692, 0), "#c9c8c4 r0.25 m1")
	for i: int in 4:
		made.rounded(Vector3(0.09, 0.02, 0.055), 0.003, Vector3(0.08 + 0.004 * i, 1.483 + i * 0.0205, 0.02), ["#b7382c r0.7", "#c9a24a r0.7"][i % 2], Vector3(0, i * 6, 0))
	made.lathe([Vector2(0.15, 0), Vector2(0.155, 0.006), Vector2(0.094, 0.012), Vector2(0.09, 0.08), Vector2(0.07, 0.1), Vector2(0, 0.088)], Vector3(0, 0.0, 0.03), "#3a3434 r0.95", Vector3(-8, 0, 0), 24)
	made.lathe([Vector2(0.093, 0), Vector2(0.092, 0.022)], Vector3(0, 0.015, 0.03), "#d9694f r0.6", Vector3(-8, 0, 0), 24)
	put(made, on)
	_hang(on, "#4a4038 r0.95", 1.02)
	look("Open the thermos", Vector3(0.1, 0.28, 0.1), Vector3(-0.09, 1.6, 0.0), ["Coffee, black, and still too hot.", "Still too hot. It’s a very good thermos."], on, "hotel_pour", -18.0)
	look("Count the reeds", Vector3(0.12, 0.1, 0.1), Vector3(0.08, 1.52, 0.03), ["Four boxes. On each: “GOOD ONES,” crossed out."], on, "page")
	look("Try on the hat", Vector3(0.3, 0.14, 0.3), Vector3(0, 0.06, 0.03), ["Too big, and worn at just the angle you’d expect."], on, "hotel_coat")


## Little Hatch, drums.
func _fill_2(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 11:
		var a := i * 2.4
		var top := Vector3(-0.1 + cos(a) * 0.045, 1.87, sin(a) * 0.045)
		made.tube([Vector3(-0.1 + cos(a) * 0.02, 1.48, sin(a) * 0.02), top], 0.0062, ["#c9a26a r0.5", "#b88c52 r0.5"][i % 2], 6)
		made.ball(Vector3(0.012, 0.02, 0.012), top, "#d8b98a r0.5", Vector3.ZERO, 6)
	made.lathe([Vector2(0.05, 0), Vector2(0.055, 0.1), Vector2(0.051, 0.1), Vector2(0.047, 0.01), Vector2(0, 0.01)], Vector3(-0.1, 1.468, 0), "#7a8a92 r0.4 m0.5")
	made.rounded(Vector3(0.13, 0.05, 0.1), 0.012, Vector3(0.08, 1.497, 0.03), "#d9cfb4 r0.8", Vector3(0, 12, 0))
	made.box(Vector3(0.134, 0.004, 0.02), Vector3(0.08, 1.523, 0.03), "#b7a888 r0.8", Vector3(0, 12, 0))
	made.rounded(Vector3(0.24, 0.05, 0.24), 0.008, Vector3(0.0, 0.03, 0.02), "#6b4629 r0.6")
	made.cylinder(0.1, 0.02, Vector3(0, 0.065, 0.02), "#3c3a38 r0.95")
	put(made, on)
	_hang(on, "#5e2e34 r0.9", 0.9)
	look("Count the drumsticks", Vector3(0.12, 0.42, 0.12), Vector3(-0.1, 1.68, 0.02), ["Eleven. All left ones.", "Eleven again. Somebody has the other eleven."], on, "jazz_back_pad_rim", -12.0)
	look("Unwrap the sandwich", Vector3(0.16, 0.08, 0.14), Vector3(0.08, 1.5, 0.05), ["Chicken. A note in Mrs. Tibbs’s hand: “NOT YOURS.” It isn’t yours either."], on, "page")
	look("Tap the practice pad", Vector3(0.24, 0.12, 0.24), Vector3(0, 0.07, 0.03), ["It’s warm in the middle.", "Somewhere past the wall, another pad answers it."], on, "jazz_back_pad_0", -2.0)


## Teddy Marsh, trumpet, late.
func _fill_3(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.cylinder(0.05, 0.045, Vector3(-0.07, 1.545, 0), "#c9c8c4 r0.25 m1", Vector3(90, 0, 0), 24)
	made.cylinder(0.044, 0.003, Vector3(-0.07, 1.545, 0.024), "#f0ead8 r0.6", Vector3(90, 0, 0), 24)
	made.box(Vector3(0.0045, 0.024, 0.002), Vector3(-0.0604, 1.5521, 0.027), "#17151a", Vector3(0, 0, -53.5)) # 1:47.
	made.box(Vector3(0.0035, 0.034, 0.002), Vector3(-0.0866, 1.5485, 0.0275), "#17151a", Vector3(0, 0, 78))
	for side: float in [-1.0, 1.0]:
		made.ball(Vector3(0.036, 0.026, 0.036), Vector3(-0.07 + side * 0.03, 1.604, 0), "#b8924e r0.32 m0.9", Vector3(0, 0, side * -25), 12)
		made.tube([Vector3(-0.07 + side * 0.03, 1.51, 0), Vector3(-0.07 + side * 0.04, 1.472, 0)], 0.004, "#b8924e r0.32 m0.9", 6)
	made.box(Vector3(0.1, 0.002, 0.18), Vector3(0.09, 1.475, 0.02), "#d9cda0 r0.9", Vector3(0, -8, 0))
	made.lathe([Vector2(0.018, 0), Vector2(0.018, 0.06), Vector2(0.01, 0.075), Vector2(0.01, 0.09), Vector2(0, 0.092)], Vector3(0.15, 1.47, -0.05), "#e8e2d2 r0.2")
	put(made, on)
	look("Wind the alarm clock", Vector3(0.13, 0.18, 0.1), Vector3(-0.07, 1.55, 0.02), ["Set for one. It must have gone off. It says 1:47.", "Set for one. He’d want ten more minutes."], on, "hotel_crank", -14.0)
	look("Read the timetable", Vector3(0.12, 0.05, 0.2), Vector3(0.09, 1.49, 0.04), ["Trains uptown. The 1:05 is circled. So is the 1:15. So is the 1:25."], on, "page")
	look("Look for his coat", Vector3(0.3, 0.9, 0.2), Vector3(0, 0.95, 0), ["An empty hanger. He isn’t in yet."], on, "mall_w15_hangers")
	var bare := pivot(Vector3(0, 1.4, 0), on)
	tube([Vector3(-0.15, -0.06, 0), Vector3(0, 0, 0), Vector3(0.15, -0.06, 0)], 0.006, "#8a5f3a r0.6", bare)


## Pearl Odom, bass.
func _fill_4(on: Node3D) -> void:
	var made := BowlingAssembly.new()
	for i: int in 7: # Knitting, long and midnight blue.
		made.rounded(Vector3(0.17, 0.018, 0.13), 0.008, Vector3(-0.06, 1.481 + i * 0.017, 0.02), ["#18203f r1", "#1e2850 r1"][i % 2], Vector3(0, sin(i * 2.0) * 3, 0))
	made.ball(Vector3(0.09, 0.085, 0.09), Vector3(0.1, 1.51, 0.03), "#1e2850 r1", Vector3.ZERO, 14)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(-0.14, 1.6, 0.05 + side * 0.02), Vector3(0.08, 1.625, 0.03 - side * 0.02)], 0.003, "#c9a26a r0.5", 6)
	made.cylinder(0.034, 0.026, Vector3(0.1, 1.48, -0.08), "#a5532a r0.15", Vector3.ZERO, 16)
	made.lathe([Vector2(0.022, 0), Vector2(0.03, 0.03), Vector2(0.03, 0.1), Vector2(0.012, 0.12), Vector2(0.012, 0.14), Vector2(0, 0.14)], Vector3(-0.1, 0.0, 0.08), "#7fa8a0 r0.15")
	for side: float in [-1.0, 1.0]: # Flat shoes for driving home.
		made.ball(Vector3(0.075, 0.06, 0.22), Vector3(0.04 + side * 0.045, 0.03, 0.04), "#4a2f24 r0.5", Vector3.ZERO, 12)
	put(made, on)
	_hang(on, "#2f4a48 r0.95", 1.05)
	look("Look at the knitting", Vector3(0.24, 0.2, 0.18), Vector3(-0.03, 1.55, 0.04), ["A scarf, midnight blue. The tag says “Teddy, so he’ll have no excuse.”", "It’s eleven feet long. He’s been late a good while."], on, "hotel_coat")
	look("Smell the rosin", Vector3(0.09, 0.07, 0.09), Vector3(0.1, 1.49, -0.07), ["Pine, and a little honey."], on)
	look("Look at her shoes", Vector3(0.2, 0.12, 0.24), Vector3(0.04, 0.05, 0.04), ["For after. She stands on a box to play, and never mentions it."], on)


## Nobody's. Clean, with one hanger.
func _fill_5(on: Node3D) -> void:
	var bare := pivot(Vector3(0, 1.4, 0), on)
	tube([Vector3(-0.15, -0.06, 0), Vector3(0, 0, 0), Vector3(0.15, -0.06, 0)], 0.006, "#8a5f3a r0.6", bare)
	_coat = pivot(Vector3.ZERO, on)
	_hang(_coat, "#18203f r0.8", 0.8)
	ball(0.012, Vector3(0.06, 1.18, 0.105), "#b8924e r0.32 m0.9", _coat)
	var cup := BowlingAssembly.new()
	cup.lathe([Vector2(0.03, 0), Vector2(0.04, 0.08), Vector2(0.036, 0.08), Vector2(0.028, 0.008), Vector2(0, 0.008)], Vector3(0, 1.47, 0.03), "#e6dabd r0.3")
	cup.cylinder(0.034, 0.002, Vector3(0, 1.535, 0.03), "#3a1f12 r0.1")
	put(cup, _coat)
	handle("Look inside", Vector3(0.34, 1.5, 0.3), Vector3(0, 0.85, 0), func(_player: Player) -> void:
		sound("mall_w15_hangers", _x(5) + Vector3(0, 1.4, 0), -12.0)
		say("A band jacket in your size, a brass pin, and a cup of coffee, still hot. Nobody saw who." if yours else "Empty, and wiped clean. There’s one hanger in it, and a strip of tape on the door with nothing written on it."), on)
	_yours(false)


func _yours(now: bool) -> void:
	yours = now
	if _tape != null:
		_tape.visible = now
	if _coat != null:
		_coat.visible = now


## A coat or jacket hung from the bar, seen from the front.
func _hang(on: Node3D, paint: String, long: float) -> void:
	var made := pivot(Vector3(0, 1.4, -0.03), on)
	part(LullBackCloth.skirt([Vector2(0.15, -long), Vector2(0.145, -long * 0.6), Vector2(0.14, -0.3), Vector2(0.15, -0.14), Vector2(0.1, -0.06), Vector2(0.035, -0.02)], Vector2(1, 0.5), 7, 0.1, Blocks.material(paint)), Vector3.ZERO, made)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.13, -0.12, 0), Vector3(side * 0.155, -0.34, 0.02), Vector3(side * 0.15, -0.62, 0.035)], 0.034, paint, made)


func capture() -> Variant:
	return {"open": open_ones(_doors), "yours": yours}


func restore(state: Variant) -> void:
	open_again(_doors, (state as Dictionary).get("open", []))
	_yours(bool((state as Dictionary).get("yours", false)))
