class_name LullBackRail
extends LullBackProp
## A rail of clothes: the band's jackets, which can be worn, or the star's gowns, which
## can be held up. One gown is not anybody's to touch, and is always pressed.

const GROUP := &"lull_back_rail"
const JACKETS: Array[Dictionary] = [
	{"name": "Vane’s", "said": "Cornelius Vane’s. The shoulders make you stand up straight."},
	{"name": "Smoke’s", "said": "Smoke’s. Two sizes up. It hangs like good news."},
	{"name": "Hatch’s", "said": "Little Hatch’s. The left cuff is worn through. There’s gravy on the right."},
	{"name": "Teddy’s", "said": "Teddy’s. Never been worn before midnight."},
	{"name": "Pearl’s", "said": "Pearl’s. Three pencils, a rosin rag, and pockets that hold."},
	{"name": "", "said": "No name in the collar. It fits."},
]
const GOWNS: Array[Dictionary] = [
	{"name": "the copper lamé", "paint": "#b56a42 r0.3 m0.7", "said": "Copper lamé. It weighs what a small dog weighs."},
	{"name": "the coral silk", "paint": "#d9694f r0.45", "said": "Coral silk, cut on the bias. A safety pin holds up the whole left side of 1941."},
	{"name": "the ivory satin", "paint": "#e6dabd r0.3", "said": "Ivory satin. Somebody has written “DON’T SIT” inside the zipper."},
	{"name": "the black crepe", "paint": "#131117 r0.8", "said": "Black crepe, for ballads. It has cried on more people than have cried on it."},
	{"name": "the blue velvet", "paint": "jazz_velvet_loose", "said": "Midnight blue velvet. A tag: “Tues.” It has just been pressed. It’s cool to the touch, and so is the hanger."},
]

@export_enum("jackets", "gowns") var style := "jackets"
@export var length := 1.6
@export var high := 1.74

var worn := -1

var _hung: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _out := -1


static func worn_near(node: Node) -> String:
	for rail: Node in node.get_tree().get_nodes_in_group(GROUP):
		if (rail as LullBackRail).worn >= 0:
			return "jacket"
	return ""


func _ready() -> void:
	remember()
	if style == "jackets":
		add_to_group(GROUP)
	var frame := BowlingAssembly.new()
	frame.tube([Vector3(-length / 2.0, high, 0), Vector3(length / 2.0, high, 0)], 0.013, "#c9c8c4 r0.25 m1", 10)
	for side: float in [-1.0, 1.0]:
		var x := side * length / 2.0
		frame.tube([Vector3(x, 0.05, 0), Vector3(x, high, 0)], 0.013, "#c9c8c4 r0.25 m1", 10)
		frame.tube([Vector3(x, 0.05, -0.22), Vector3(x, 0.05, 0.22)], 0.013, "#c9c8c4 r0.25 m1", 8)
		for z: float in [-0.21, 0.21]:
			frame.cylinder(0.024, 0.018, Vector3(x, 0.024, z), "#1b1a1c r0.6", Vector3(0, 0, 90), 12)
	put(frame)
	var clothes := _clothes()
	for i: int in clothes.size():
		var one := pivot(Vector3(_home(i), high, 0))
		if style == "jackets":
			_jacket(one, String(clothes[i].name))
		else:
			_gown(one, String(clothes[i].paint), i)
		_hung.append(one)
		_handles.append(handle("", Vector3(0.16, 0.95 if style == "jackets" else 1.3, 0.46), Vector3(0, -0.52 if style == "jackets" else -0.7, 0), _use.bind(i), one))
		await FloorManager.breathe(self)
	_settle(true)


func _clothes() -> Array[Dictionary]:
	return JACKETS if style == "jackets" else GOWNS


func _home(i: int) -> float:
	return lerpf(-length / 2.0 + 0.17, length / 2.0 - 0.17, float(i) / (_clothes().size() - 1))


func _use(player: Player, i: int) -> void:
	if style == "jackets":
		wear(-1 if worn == i else i)
		if worn >= 0:
			say(String(JACKETS[i].said))
		else:
			say("Back on the rail.")
		return
	sound("tv_makeup_hanger", Vector3(_home(i), high, 0), -8.0)
	_out = -1 if _out == i else i
	if _out >= 0:
		say(String(GOWNS[i].said))
	_settle(false)
	if player == null:
		return


## Puts on one of the band's jackets, or none.
func wear(i: int) -> void:
	if i != worn:
		sound("hotel_coat", Vector3(_home(maxi(i, 0)), high - 0.3, 0), -7.0)
	worn = i
	_settle(false)
	var home := club()
	if home != null:
		home.tell(&"jacket", {"whose": String(JACKETS[i].name) if i >= 0 else ""})


func _settle(instant: bool) -> void:
	for i: int in _hung.size():
		var where := Vector3(_home(i), high, 0)
		var turned := 0.12 * sin(i * 2.3)
		if style == "jackets":
			_hung[i].get_child(0).visible = worn != i
			var whose := String(JACKETS[i].name)
			_handles[i].prompt = "Hang it back up" if worn == i else ("Try on %s jacket" % whose if not whose.is_empty() else "Try on the last jacket")
		else:
			_handles[i].prompt = "Hang it back" if _out == i else "Hold up %s" % GOWNS[i].name
			if _out == i: # Turned to face whoever is looking.
				where.z = 0.24
				turned = -PI / 2.0
		if instant:
			_hung[i].position = where
			_hung[i].rotation.y = turned
		else:
			var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			tween.tween_property(_hung[i], "position", where, 0.5)
			tween.tween_property(_hung[i], "rotation:y", turned, 0.5)


## Clothes hang edge on: their fronts face +X.
func _jacket(on: Node3D, whose: String) -> void:
	var cloth := pivot(Vector3.ZERO, on)
	cloth.rotation.y = PI / 2.0
	var made := BowlingAssembly.new()
	var navy := "#18203f r0.75"
	made.tube([Vector3(0, -0.05, 0), Vector3(0, -0.01, 0), Vector3(0.016, 0.012, 0), Vector3(0, 0.024, 0), Vector3(-0.014, 0.012, 0)], 0.0028, "#c9c8c4 r0.25 m1", 5)
	made.tube([Vector3(-0.19, -0.105, 0), Vector3(0, -0.05, 0), Vector3(0.19, -0.105, 0)], 0.009, "#8a5f3a r0.6", 6)
	for side: float in [-1.0, 1.0]:
		made.lathe([Vector2(0.044, -0.6), Vector2(0.05, -0.32), Vector2(0.058, -0.06), Vector2(0.05, 0.0), Vector2(0.02, 0.028), Vector2(0, 0.03)], Vector3(side * 0.205, -0.12, 0), navy, Vector3(0, 0, side * 5), 14)
		made.cylinder(0.046, 0.035, Vector3(side * 0.252, -0.655, 0), "#e8e4da r0.8", Vector3(0, 0, side * 5), 14)
		# Shawl lapels in coral, down to one button.
		made.prism(PackedVector2Array([Vector2(side * 0.004, -0.46), Vector2(side * 0.07, -0.24), Vector2(side * 0.075, -0.14), Vector2(side * 0.045, -0.06), Vector2(side * 0.028, -0.08)]), 0.008, Vector3(0, 0, 0.094), "#d9694f r0.45", Vector3(3, 0, 0))
	made.ball(Vector3(0.018, 0.018, 0.01), Vector3(0.006, -0.49, 0.103), "#b8924e r0.32 m0.9", Vector3.ZERO, 10)
	made.prism(PackedVector2Array([Vector2(-0.035, -0.08), Vector2(0.035, -0.08), Vector2(0.004, -0.43)]), 0.004, Vector3(0, 0, 0.09), "#e8e4da r0.8", Vector3(3, 0, 0))
	made.box(Vector3(0.05, 0.02, 0.005), Vector3(-0.1, -0.3, 0.098), "#e8e4da r0.8", Vector3(4, -14, 0))
	put(made, cloth)
	part(LullBackCloth.skirt([Vector2(0.225, -0.78), Vector2(0.212, -0.5), Vector2(0.21, -0.28), Vector2(0.215, -0.16), Vector2(0.17, -0.09), Vector2(0.07, -0.05), Vector2(0.05, -0.04)], Vector2(1, 0.44), 6, 0.04, Blocks.material(navy)), Vector3.ZERO, cloth)
	if not whose.is_empty():
		words(whose.replace("’s", ""), 0.03, Vector3(0, -0.028, -0.05), Color("2a2f4a"), "hand", cloth)


func _gown(on: Node3D, paint: String, i: int) -> void:
	var cloth := pivot(Vector3.ZERO, on)
	cloth.rotation.y = PI / 2.0
	var made := BowlingAssembly.new()
	made.tube([Vector3(0, -0.05, 0), Vector3(0, -0.01, 0), Vector3(0.016, 0.012, 0), Vector3(0, 0.024, 0), Vector3(-0.014, 0.012, 0)], 0.0028, "#c9c8c4 r0.25 m1", 5)
	made.tube([Vector3(-0.16, -0.09, 0), Vector3(0, -0.05, 0), Vector3(0.16, -0.09, 0)], 0.012, "#e6c9c0 r0.8", 6)
	for side: float in [-1.0, 1.0]:
		made.tube([Vector3(side * 0.09, -0.07, 0.0), Vector3(side * 0.1, -0.2, 0.045)], 0.006 if i != 3 else 0.03, paint if paint.begins_with("#") else "#18203f r0.8", 6)
	if i == 0: # A copper belt, and beads on the ivory.
		made.lathe([Vector2(0.128, 0), Vector2(0.13, 0.02), Vector2(0.126, 0.04)], Vector3(0, -0.52, 0), "#8f4e2e r0.25 m0.9")
	elif i == 2:
		for n: int in 26:
			var a := TAU * n / 26.0
			made.ball(Vector3.ONE * 0.012, Vector3(sin(a) * 0.172, -0.24 - 0.02 * cos(a * 2.0), cos(a) * 0.088), "#f4efe2 r0.15", Vector3.ZERO, 6)
	elif i == 4:
		made.box(Vector3(0.05, 0.03, 0.001), Vector3(0.08, -0.03, 0.03), "#e9dfc4 r0.9", Vector3(0, 0, -14))
	put(made, cloth)
	part(LullBackCloth.skirt([Vector2(0.24, -1.42), Vector2(0.21, -1.1), Vector2(0.185, -0.82), Vector2(0.17, -0.66), Vector2(0.122, -0.5), Vector2(0.15, -0.34), Vector2(0.158, -0.24), Vector2(0.14, -0.21)], Vector2(1, 0.5), 9, 0.2, Blocks.material(paint)), Vector3.ZERO, cloth)
	if i == 4:
		words("Tues.", 0.022, Vector3(0.08, -0.03, 0.032), Color("2a2f4a"), "hand", cloth).rotation.z = deg_to_rad(-14)


func capture() -> Variant:
	return worn


func restore(state: Variant) -> void:
	worn = int(state)
	_settle(true)
