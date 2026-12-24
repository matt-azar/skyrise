class_name HauntedButtonCabinet
extends HauntedSleep
## Twenty small drawers of buttons, and of things that were near the buttons.
## The carcass is data. The origin is on the floor at the wall.

const COLUMNS := 5
const ROWS := 4
const CELL := Vector2(0.23, 0.15)
const LOW := Vector3(-0.46, 0.82, 0.36)
const DEEP := 0.24
## Each drawer's label, contents and line.
const DRAWERS: Array[Array] = [
	["Black", "#121014 r0.2", "Black buttons."], ["Blacker", "#050506 r0.1", "Blacker buttons. You can tell only when you put one beside the other."], ["Jet", "#0e0d12 r0.05", "Jet, for widows."], ["Bone", "haunted_bone", "Bone buttons. It doesn't say whose."], ["Shell", "#d8d2ce r0.15", "Mother-of-pearl. Someone else's mother."],
	["Brass", "haunted_brass", "Brass, off a uniform. One has a dent the size of a bullet."], ["Teeth", "teeth", "Teeth. They are filed under buttons because they have been used as buttons."], ["Eyes", "eyes", "Glass eyes, from the toy hospital. All of them were facing the wall."], ["Pins", "pins", "Pins, for shrouds. Twenty-seven to a customer."], ["Thimbles", "thimbles", "Thimbles. Very small ones at the back."],
	["Odd", "#8a3a30 r0.4", "Odd buttons. Your coat is missing one just like the red one."], ["Even", "#3a5a6a r0.4", "Even buttons. There are thirteen."], ["Lost", "none", "Empty. That is what lost means."], ["Found", "coin", "A coin, a key, a baby's ring, and a button off your sleeve."], ["Spares", "#6a5a40 r0.6", "Spare buttons for clothes that were buried."],
	["Hooks", "hooks", "Hooks. The eyes are in another drawer."], ["Moths", "moths", "It says moths. It is accurate."], ["String", "string", "String too short to save. Saved."], ["Hair", "hair", "Hair, braided, with a name on each. For brooches."], ["Drawers", "drawer", "A drawer with a smaller set of drawers in it. They open too, but not for fingers your size."],
]

var _flock: CPUParticles3D


func _ready() -> void:
	remember()
	_flock = moths(Vector3(-0.2, 1.3, 0.5), 10)
	for i: int in DRAWERS.size():
		var row := i / COLUMNS
		var at := LOW + Vector3(CELL.x * (i % COLUMNS), CELL.y * (ROWS - 1 - row), 0)
		var face := pivot(at)
		part(HotelParts.shared("haunted_button_drawer", _front), Vector3.ZERO, face)
		var label := words(DRAWERS[i][0], 0.021, Vector3(0, 0.03, 0.0165), Color("2a1c12"), "serif", face)
		label.visibility_range_end = 4.0
		var tray := pivot(Vector3(0, -CELL.y / 2.0 + 0.022, -DEEP / 2.0), face)
		tray.hide()
		var one := Moving.new()
		one.node = face
		one.property = ^"position:z"
		one.shut_at = at.z
		one.open_at = at.z + DEEP * 0.72
		one.title = "the drawer: " + String(DRAWERS[i][0])
		one.open_sound = "drawer_open"
		one.shut_sound = "drawer_close"
		one.seconds = 0.35
		one.handle = handle("", Vector3(CELL.x - 0.01, CELL.y - 0.01, 0.05), Vector3(0, 0, 0.03), func(_player: Player) -> void: move(one, not one.is_open), face)
		one.changed = func(now: bool, instant: bool) -> void:
			if now:
				if tray.get_child_count() == 0:
					_fill(tray, DRAWERS[i][1], i)
				tray.show()
				if not instant:
					Captions.say(self, DRAWERS[i][2])
					if DRAWERS[i][1] == "moths":
						_flock.position = at + Vector3(0, 0.05, 0.15)
						_flock.restart()
						sound(A + "moths", at, -8.0)
					elif i != 12:
						sound(A + "buttons", at, -16.0, randf_range(0.9, 1.15))
			elif instant:
				tray.hide()
			else:
				one.tween.tween_callback(tray.hide)
		moving.append(one)
		one.handle.prompt = "Open " + one.title


static func _front() -> Array:
	return [HotelParts.box(CELL.x - 0.014, CELL.y - 0.014, 0.018, 0, -(CELL.y - 0.014) / 2.0, 0.0, "haunted_wood", 0.004),
		HotelParts.box(0.12, 0.036, 0.003, 0, 0.012, 0.0095, "haunted_brass"), HotelParts.box(0.108, 0.026, 0.004, 0, 0.017, 0.0105, "#d8caa4 r0.9"),
		HotelParts.turned(HotelParts.lathe([Vector2(0, 0), Vector2(0.012, 0), Vector2(0.006, 0.008), Vector2(0.012, 0.018), Vector2(0, 0.024)] as Array[Vector2], 0, -0.035, 0.009, "haunted_brass"), Vector3(90, 0, 0)),
		HotelParts.box(CELL.x - 0.03, 0.006, DEEP, 0, -CELL.y / 2.0 + 0.014, -DEEP / 2.0, "#4a3626 r0.9"),
		HotelParts.box(0.008, CELL.y * 0.6, DEEP, -CELL.x / 2.0 + 0.018, -CELL.y / 2.0 + 0.014, -DEEP / 2.0, "#4a3626 r0.9"),
		HotelParts.box(0.008, CELL.y * 0.6, DEEP, CELL.x / 2.0 - 0.018, -CELL.y / 2.0 + 0.014, -DEEP / 2.0, "#4a3626 r0.9"),
		HotelParts.box(CELL.x - 0.03, CELL.y * 0.6, 0.008, 0, -CELL.y / 2.0 + 0.014, -DEEP, "#4a3626 r0.9")]


## Made the first time a drawer opens.
func _fill(tray: Node3D, what: String, seeds: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seeds
	var spot := func() -> Vector3: return Vector3(dice.randf_range(-0.078, 0.078), 0.003, dice.randf_range(-0.09, 0.1))
	match what:
		"none":
			return
		"teeth":
			for i: int in 20:
				var tooth := lathe([Vector2(0, 0), Vector2(0.003, 0.002), Vector2(0.0042, 0.01), Vector2(0.0046, 0.016), Vector2(0, 0.018)] as Array[Vector2], spot.call() as Vector3 + Vector3(0, 0.004, 0), "#d8ccac r0.3", tray)
				tooth.rotation = Vector3(PI / 2.0, dice.randf() * TAU, 0)
		"eyes":
			for i: int in 9:
				var eye := pivot(Vector3((i % 3 - 1) * 0.052, 0.014, (i / 3 - 1) * 0.06 + 0.02), tray)
				ball(0.013, Vector3.ZERO, "#dcd8d0 r0.06", eye)
				part(HauntedShapes.sphere(Vector3(0.013, 0.013, 0.004), Blocks.material(["#4a6a7a r0.05", "#5a3a20 r0.05", "#4a6a4a r0.05"][i % 3]), 12), Vector3(0, 0, 0.0115), eye)
				part(HauntedShapes.sphere(Vector3(0.006, 0.006, 0.003), Blocks.material("#050505 r0.05"), 10), Vector3(0, 0, 0.0132), eye)
				eye.rotation = Vector3(-0.75, 0, 0) # All of them look up at you.
			return # Not fused, so that they shine.
		"pins", "hooks", "hair", "string":
			for i: int in 27:
				var at: Vector3 = spot.call()
				var long := 0.03 if what == "pins" else 0.014 if what == "hooks" else 0.07
				var way := Vector3(cos(i * 1.9), 0, sin(i * 1.9)) * long / 2.0
				var bend := Vector3(-way.z, 0.01, way.x) * (0.0 if what == "pins" else 0.8)
				var paint: String = {"pins": "haunted_silver", "hooks": "haunted_iron", "hair": ["#3a2418 r0.6", "#a89878 r0.6", "#141012 r0.6"][i % 3], "string": "#a8987a r1"}[what]
				tube([at - way, at + bend, at + way] as Array[Vector3], 0.0006 if what == "pins" else 0.0009 if what == "hooks" else 0.0028, paint, tray)
				if what == "pins":
					ball(0.0014, at + way, paint, tray)
		"thimbles":
			for i: int in 9:
				var size := 1.0 - 0.07 * i
				lathe([Vector2(0.0095, 0), Vector2(0.0085, 0.012), Vector2(0.006, 0.02), Vector2(0, 0.022)] as Array[Vector2], Vector3((i % 3 - 1) * 0.045, 0.003, 0.07 - (i / 3) * 0.055), "haunted_silver", tray).scale = Vector3.ONE * size
		"coin":
			lathe([Vector2(0, 0), Vector2(0.015, 0), Vector2(0.015, 0.002), Vector2(0, 0.002)] as Array[Vector2], Vector3(-0.04, 0.003, 0.03), "haunted_silver", tray)
			tube(HauntedSleepChest._ring(0.006, Vector3(0.03, 0.005, 0.05), true), 0.001, "haunted_brass", tray)
			tube(HauntedSleepChest._ring(0.009, Vector3(0.02, 0.005, -0.03), true), 0.002, "haunted_iron", tray)
			tube([Vector3(0.029, 0.005, -0.03), Vector3(0.07, 0.005, -0.01)] as Array[Vector3], 0.0022, "haunted_iron", tray)
			_button(tray, Vector3(-0.02, 0.003, -0.05), 0.008, "#4a5a7a r0.4")
		"moths":
			for i: int in 7:
				var at: Vector3 = spot.call()
				for side: float in [-1.0, 1.0]:
					part(HauntedShapes.prism(PackedVector2Array([Vector2(0, 0), Vector2(0.018 * side, 0.004), Vector2(0.014 * side, 0.016), Vector2(0.002 * side, 0.01)]), 0.0008, Blocks.material("#8a7a5c r1")), at, tray).rotation.x = -PI / 2.0
		"drawer":
			rounded(Vector3(0.12, 0.06, 0.07), 0.003, Vector3(0, 0.032, 0.02), "haunted_wood", tray)
			for i: int in 6:
				box(Vector3(0.034, 0.024, 0.003), Vector3((i % 3 - 1) * 0.038, 0.018 + 0.028 * (i / 3), 0.0565), "#4a2c1a r0.5", tray)
				ball(0.002, Vector3((i % 3 - 1) * 0.038, 0.018 + 0.028 * (i / 3), 0.059), "haunted_brass", tray)
		_:
			for i: int in 26 if seeds != 11 else 13:
				_button(tray, spot.call() as Vector3 + Vector3(0, 0.002 * (i % 4), 0), dice.randf_range(0.005, 0.011), what if i > 0 or seeds != 10 else "#b01c1c r0.3")
	fuse(tray)


func _button(tray: Node3D, at: Vector3, radius: float, paint: String) -> void:
	var one := part(HauntedShapes.lathe(PackedVector2Array([Vector2(0, 0.001), Vector2(radius * 0.7, 0), Vector2(radius, 0.002), Vector2(radius, 0.0032), Vector2(radius * 0.75, 0.0028), Vector2(0, 0.0022)]), Blocks.material(paint), 12), at, tray)
	one.rotation = Vector3(sin(at.x * 900.0) * 0.25, 0, cos(at.z * 700.0) * 0.25)
