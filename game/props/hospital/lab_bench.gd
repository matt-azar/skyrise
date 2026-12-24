class_name HospitalLabBench
extends Prop
## The drawers and cupboard doors of a slate bench. `bays` says what is under it from
## left to right, each with its width: "d0.5 c0.6 k0.7" is drawers, a cupboard and
## a place for knees. The bench itself is in the prop's data.

## What a drawer holds, and what there is to say about it.
const FINDS: Dictionary[String, String] = {
	"corks": "Corks, by size. One is from champagne.",
	"labels": "Blank labels. The top one says: this is a label.",
	"pencils": "Pencils. Every one has been chewed by a scientist.",
	"glass": "Glass rods, asleep in cotton wool.",
	"biscuits": "Ginger biscuits, under H for Hungry.",
	"tubing": "Rubber tubing, enough to reach the roof.",
	"spoons": "Spoons. For chemicals, except this one, which is for sugar.",
	"photograph": "Everybody on the night shift, in 1951. One of them moved.",
	"thermometers": "Four thermometers. They do not agree.",
	"marbles": "Marbles. The label says: atoms.",
	"gloves": "Gloves, left. The right ones are in Surgery.",
	"cards": "A hand of cards, face down. It would be rude.",
	"tickets": "Elevator tickets. There were never elevator tickets.",
	"string": "String too short to use. It says so.",
	"stamps": "Four stamps, all with one corner missing.",
}
const TOP := 0.855
const FOOT := 0.1
const DEEP := 0.44
const FRONT := 0.31

@export var bays := "d0.5"
@export var holds: Array = []

var _slides: Array[Node3D] = []
var _open: Array[bool] = []
var _prompts: Array[Interactable] = []
var _swings: Array[bool] = [] # True for a door.
var _found: Array[String] = []


func _ready() -> void:
	remember()
	var total := 0.0
	for bay: String in bays.split(" "):
		total += bay.substr(1).to_float()
	var x := -total / 2.0
	var find := 0
	for bay: String in bays.split(" "):
		var wide := bay.substr(1).to_float()
		if bay[0] == "d":
			var tall := (TOP - FOOT) / 3.0
			for i: int in 3:
				_drawer(Vector3(x + wide / 2.0, TOP - tall * (i + 0.5), FRONT), Vector2(wide - 0.012, tall - 0.012), String(holds[find]) if find < holds.size() else "string")
				find += 1
		elif bay[0] == "c":
			_door(Vector3(x, (TOP + FOOT) / 2.0, FRONT), Vector2(wide, TOP - FOOT))
		x += wide


func capture() -> Array:
	return _open.duplicate()


func restore(state: Variant) -> void:
	var saved: Array = state if state is Array else []
	for i: int in mini(saved.size(), _open.size()):
		_move(i, bool(saved[i]), true)


func _drawer(at: Vector3, size: Vector2, what: String) -> void:
	var slide := pivot(at)
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(size.x, size.y, 0.02), 0.004, "hospital_birch"), Vector3(0, 0, 0.01)],
		[Shapes.sphere(Vector3(0.1, 0.032, 0.04), Blocks.material(HospitalLab.STEEL), 14), Vector3(0, 0.01, 0.022)],
		[Blocks.box_mesh(Vector3(0.07, 0.026, 0.001), HospitalLab.PAPER), Vector3(0, 0.055, 0.0206)],
	]), Vector3.ZERO, slide)
	var index := _slides.size()
	_add(slide, handle("Open the drawer", Vector3(size.x, size.y, 0.05), Vector3(0, 0, 0.02), func(_player: Player) -> void: _move(index, not _open[index]), slide), false, what)


func _door(at: Vector3, size: Vector2) -> void:
	var hinge := pivot(at)
	part(HospitalLab.joined([
		[Blocks.rounded_mesh(Vector3(size.x - 0.012, size.y - 0.012, 0.02), 0.004, "hospital_birch"), Vector3(size.x / 2.0, 0, 0.01)],
		[Blocks.rounded_mesh(Vector3(size.x - 0.12, size.y - 0.14, 0.006), 0.002, "hospital_birch"), Vector3(size.x / 2.0, 0, 0.022)],
		[Blocks.rounded_mesh(Vector3(0.016, 0.1, 0.022), 0.006, HospitalLab.STEEL), Vector3(size.x - 0.04, 0.12, 0.03)],
	]), Vector3.ZERO, hinge)
	var index := _slides.size()
	_add(hinge, handle("Open the cupboard", Vector3(size.x, size.y, 0.05), Vector3(size.x / 2.0, 0, 0.02), func(_player: Player) -> void: _move(index, not _open[index]), hinge), true, "")


func _add(slide: Node3D, button: Interactable, swings: bool, what: String) -> void:
	_slides.append(slide)
	_prompts.append(button)
	_swings.append(swings)
	_open.append(false)
	_found.append(what)


func _move(index: int, now: bool, instant := false) -> void:
	_open[index] = now
	var slide := _slides[index]
	var name_of := "cupboard" if _swings[index] else "drawer"
	_prompts[index].prompt = ("Close the " if now else "Open the ") + name_of
	if now and not _swings[index] and not slide.has_node(^"Tray"):
		_fill(slide, _found[index])
	var path := ^"rotation:y" if _swings[index] else ^"position:z"
	var to := (-1.75 if _swings[index] else FRONT + 0.27) if now else (0.0 if _swings[index] else FRONT)
	if instant:
		slide.set_indexed(path, to)
		return
	if _swings[index]:
		sound("cupboard_open" if now else "cupboard_close", slide.position, -12.0)
	else:
		sound("drawer_open" if now else "drawer_close", slide.position, -12.0, randf_range(0.95, 1.06))
		if now:
			Captions.say(self, FINDS.get(_found[index], ""), 3.5)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(slide, path, to, 0.35)


## The tray behind a drawer's front, with its things, made when first opened.
func _fill(slide: Node3D, what: String) -> void:
	var wide := ((slide.get_child(0) as MeshInstance3D).mesh.get_aabb().size.x) - 0.04
	const LONG := 0.34
	const LOW := -0.085
	var parts: Array[Array] = [
		[Blocks.box_mesh(Vector3(wide, 0.008, LONG), "#d8c098 r0.8"), Vector3(0, LOW, -LONG / 2.0)],
		[Blocks.box_mesh(Vector3(0.01, 0.12, LONG), "#d8c098 r0.8"), Vector3(wide / 2.0, LOW + 0.06, -LONG / 2.0)],
		[Blocks.box_mesh(Vector3(0.01, 0.12, LONG), "#d8c098 r0.8"), Vector3(-wide / 2.0, LOW + 0.06, -LONG / 2.0)],
		[Blocks.box_mesh(Vector3(wide, 0.12, 0.01), "#d8c098 r0.8"), Vector3(0, LOW + 0.06, -LONG)],
	]
	var base := LOW + 0.005
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(what)
	var spot := func() -> Vector3: return Vector3(dice.randf_range(-0.42, 0.42) * wide, base, dice.randf_range(-0.27, -0.06))
	match what:
		"corks":
			for i: int in 16:
				var size := dice.randf_range(0.014, 0.032)
				parts.append([Blocks.cylinder_mesh(Vector3(size, size * 1.2, size), HospitalLab.CORK), HospitalLab.turned((spot.call() as Vector3) + Vector3(0, size / 2.0, 0), Vector3(90, dice.randf() * 180.0, 0))])
		"labels", "tickets", "stamps", "cards":
			var tint: String = {"labels": "#f0e8d0 r0.9", "tickets": "#d88a5a r0.9", "stamps": "#2c48a0 r0.8", "cards": "#a02a20 r0.6"}[what]
			for i: int in 9:
				parts.append([Blocks.box_mesh(Vector3(0.062, 0.001, 0.09) * (0.45 if what == "stamps" else 1.0), tint), HospitalLab.turned((spot.call() as Vector3) + Vector3(0, 0.001 * (i + 1), 0), Vector3(0, dice.randf_range(-40, 40), 0))])
		"pencils", "glass", "thermometers", "spoons":
			var tint: String = {"pencils": "#d8a020 r0.5", "glass": "#cfe4ea r0.05 a0.5", "thermometers": "#e8eef0 r0.05 a0.7", "spoons": HospitalLab.STEEL}[what]
			if what == "glass":
				parts.append([Blocks.rounded_mesh(Vector3(wide * 0.86, 0.02, 0.26), 0.009, "#f4f2ec r1"), Vector3(0, base + 0.01, -0.17)])
			for i: int in 7:
				var at := Vector3((i - 3) * wide * 0.12, base + (0.024 if what == "glass" else 0.005), -0.17 + dice.randf_range(-0.02, 0.02))
				parts.append([Blocks.cylinder_mesh(Vector3(0.008, 0.19, 0.008), tint), HospitalLab.turned(at, Vector3(90, dice.randf_range(-9, 9), 0))])
				if what == "spoons":
					parts.append([Shapes.sphere(Vector3(0.03, 0.01, 0.045), Blocks.material(HospitalLab.STEEL), 10), at + Vector3(0, 0.001, 0.1)])
				elif what == "thermometers":
					parts.append([Shapes.sphere(Vector3(0.01, 0.01, 0.018), Blocks.material("#a01c1c r0.2"), 8), at + Vector3(0, 0, 0.1)])
		"biscuits":
			parts.append([Blocks.rounded_mesh(Vector3(0.2, 0.02, 0.2), 0.008, "#a8b4c8 r0.4 m0.5"), Vector3(0, base + 0.01, -0.17)])
			for i: int in 9:
				parts.append([Blocks.cylinder_mesh(Vector3(0.052, 0.01, 0.052), "#a8642c r0.9"), Vector3((i % 3 - 1) * 0.056, base + 0.027 + 0.002 * (i % 2), -0.17 + (i / 3 - 1) * 0.056)])
		"tubing", "string":
			for i: int in 3:
				parts.append([Shapes.tube(HospitalLab.helix(Vector3((i - 1) * wide * 0.27, base + 0.008, -0.17), 0.045 + 0.006 * i, 0.03, 3.0), 0.006 if what == "tubing" else 0.0022, Blocks.material(HospitalLab.RUBBER if what == "tubing" else "#d8c8a0 r0.95"), 6), Vector3.ZERO])
		"marbles":
			for i: int in 14:
				parts.append([Shapes.sphere(Vector3.ONE * 0.018, Blocks.material(["#2c50c8 r0.05", "#c83a2c r0.05", "#e0b030 r0.05", "#f0ece0 r0.05"][i % 4]), 10), (spot.call() as Vector3) + Vector3(0, 0.009, 0)])
		"gloves":
			for i: int in 3:
				parts.append([Blocks.rounded_mesh(Vector3(0.09, 0.016, 0.16), 0.007, "#a85a34 r0.8"), HospitalLab.turned(Vector3((i - 1) * 0.08, base + 0.009 + 0.012 * i, -0.17), Vector3(0, 14 * i - 14, 0))])
		"photograph":
			parts.append([Blocks.box_mesh(Vector3(0.2, 0.002, 0.14), "#f0eadc r0.5"), HospitalLab.turned(Vector3(0, base + 0.002, -0.16), Vector3(0, 6, 0))])
			parts.append([Blocks.box_mesh(Vector3(0.184, 0.001, 0.124), "#6a5c4c r0.35"), HospitalLab.turned(Vector3(0, base + 0.0035, -0.16), Vector3(0, 6, 0))])
			for i: int in 9: # Nine of them in white, one a little blurred.
				var at := Vector3((i - 4) * 0.019, base + 0.0045, -0.155 + 0.012 * (i % 2))
				parts.append([Blocks.box_mesh(Vector3(0.014 if i != 6 else 0.02, 0.0006, 0.034), "#d8d0c0 r0.5" if i != 6 else "#a89c8c r0.5"), at])
				parts.append([Shapes.sphere(Vector3(0.0095, 0.001, 0.0105) if i != 6 else Vector3(0.017, 0.001, 0.011), Blocks.material("#b89c84 r0.5"), 8), at + Vector3(0, 0.0002, -0.022)])
	var tray := part(HospitalLab.joined(parts), Vector3.ZERO, slide)
	tray.name = "Tray"
