extends Prop
## Furniture whose drawers slide and doors swing, with things inside. The still
## carcass is the prop's boxes.
##
## `drawers` and `doors` hold dictionaries:
##   drawer: at [x, y, z] of the front's middle, size [w, h, depth], title, material,
##           note (what a closer look says), holds (a list of things, below)
##   door:   at, size [w, h], right, glass, title
## Things: ["model", id, x, z, yaw, scale], ["doc", "file/id", x, z, yaw],
##   ["eggs", columns, rows, spacing, length], ["box", w, h, d, x, z, material],
##   ["jar", radius, height, x, z], ["tag", words, x, z], ["map", w, d]

@export var drawers: Array = []
@export var doors: Array = []

var _open: Dictionary[String, bool] = {}
var _slides: Array[Dictionary] = []
var _hinges: Array[Dictionary] = []


func _ready() -> void:
	remember()
	for drawer: Dictionary in drawers:
		_make_drawer(drawer)
	for door: Dictionary in doors:
		_make_door(door)


func capture() -> Dictionary:
	return {"drawers": _slides.map(func(slide: Dictionary) -> bool: return slide.open),
			"doors": _hinges.map(func(hinge: Dictionary) -> bool: return hinge.open)}


func restore(state: Dictionary) -> void:
	var slid: Array = state.get("drawers", [])
	for i: int in mini(slid.size(), _slides.size()):
		slide_to(i, slid[i], true)
	var swung: Array = state.get("doors", [])
	for i: int in mini(swung.size(), _hinges.size()):
		swing_to(i, swung[i], true)


func slide_to(index: int, open: bool, instant := false) -> void:
	var slide := _slides[index]
	slide.open = open
	var node: Node3D = slide.node
	var inside: Node3D = slide.inside
	(slide.handle as Interactable).prompt = ("Close " if open else "Open ") + String(slide.title)
	(slide.look as Interactable).enabled = open
	_enable_documents(inside, open)
	var reach: float = slide.home + (slide.pull if open else 0.0)
	if open:
		inside.show()
	if instant:
		node.position.z = reach
		inside.visible = open
		return
	if open:
		# An open drawer hides the ones under it, so only one in a stack stays out.
		for other: int in _slides.size():
			if other != index and _slides[other].open and is_equal_approx((_slides[other].node as Node3D).position.x, node.position.x):
				slide_to(other, false)
	sound("museum_off_drawer", node.position, -12.0, 1.0 if open else 1.15)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(node, "position:z", reach, 0.45)
	if not open:
		tween.tween_callback(func() -> void: inside.visible = slide.open)


func swing_to(index: int, open: bool, instant := false) -> void:
	var hinge := _hinges[index]
	hinge.open = open
	var node: Node3D = hinge.node
	(hinge.handle as Interactable).prompt = ("Close " if open else "Open ") + String(hinge.title)
	var turn := deg_to_rad(112.0) * (1.0 if hinge.right else -1.0) if open else 0.0
	if instant:
		node.rotation.y = turn
		return
	sound("door_open" if open else "door_close", node.position, -14.0, 1.4)
	create_tween().set_trans(Tween.TRANS_SINE).tween_property(node, "rotation:y", turn, 0.5)


func _make_drawer(drawer: Dictionary) -> void:
	var size: Array = drawer.size
	var wide: float = size[0]
	var tall: float = size[1]
	var deep: float = size[2]
	var material: String = drawer.get("material", "museum_walnut")
	var node := pivot(Vector3(drawer.at[0], drawer.at[1], drawer.at[2]))
	rounded(Vector3(wide - 0.008, tall - 0.008, 0.022), 0.005, Vector3(0, 0, 0.0), material, node)
	var batch := MuseumStores.Batch.new()
	batch.box(Vector3(wide - 0.05, 0.01, deep), Vector3(0, -tall / 2.0 + 0.015, -deep / 2.0 - 0.01), "#a98f6a r0.8")
	for side: float in [-1.0, 1.0]:
		batch.box(Vector3(0.012, tall * 0.6, deep), Vector3(side * (wide / 2.0 - 0.03), -tall * 0.17, -deep / 2.0 - 0.01), "#a98f6a r0.8")
	batch.box(Vector3(wide - 0.05, tall * 0.6, 0.012), Vector3(0, -tall * 0.17, -deep - 0.01), "#a98f6a r0.8")
	for x: float in ([-0.3, 0.3] if wide > 0.8 else [0.0]):
		batch.box(Vector3(0.09, 0.012, 0.022), Vector3(x * wide, -0.012, 0.02), "museum_brass")
		if tall > 0.1:
			batch.box(Vector3(0.075, 0.034, 0.004), Vector3(x * wide, minf(0.03, tall * 0.25), 0.012), "museum_brass")
			batch.box(Vector3(0.066, 0.026, 0.004), Vector3(x * wide, minf(0.03, tall * 0.25), 0.013), "#e9e0c8 r0.8")
	batch.done(node)
	var inside := pivot(Vector3(0, -tall / 2.0 + 0.022, -deep / 2.0 - 0.01), node)
	for thing: Array in drawer.get("holds", []):
		_put(inside, thing)
	inside.hide()
	var index := _slides.size()
	var title: String = drawer.get("title", "drawer")
	var pull := handle("", Vector3(wide - 0.01, tall - 0.01, 0.07), Vector3(0, 0, 0.02),
			func(_player: Player) -> void: slide_to(index, not _slides[index].open), node)
	var look := handle("Look closer", Vector3(wide - 0.06, 0.02, deep * 0.7), Vector3(0, -tall / 2.0 + 0.012, -deep * 0.4),
			func(_player: Player) -> void: Captions.say(self, drawer.get("note", "Empty.")), node)
	_slides.append({"node": node, "inside": inside, "home": node.position.z, "pull": deep * 0.8, "title": title,
			"handle": pull, "look": look, "open": false})
	look.enabled = false
	_enable_documents(inside, false)
	pull.prompt = "Open " + title


func _make_door(door: Dictionary) -> void:
	var wide: float = door.size[0]
	var tall: float = door.size[1]
	var right: bool = door.get("right", false)
	var side := 1.0 if right else -1.0
	var node := pivot(Vector3(door.at[0] + side * wide / 2.0, door.at[1], door.at[2]))
	var batch := MuseumStores.Batch.new()
	var middle := -side * wide / 2.0
	var material: String = door.get("material", "museum_walnut")
	if door.get("glass", true):
		for x: float in [-1.0, 1.0]:
			batch.box(Vector3(0.05, tall - 0.006, 0.025), Vector3(middle + x * (wide / 2.0 - 0.028), 0, 0), material)
			batch.box(Vector3(wide - 0.1, 0.05, 0.025), Vector3(middle, x * (tall / 2.0 - 0.028), 0), material)
		batch.box(Vector3(wide - 0.1, tall - 0.1, 0.005), Vector3(middle, 0, 0), "glass")
	else:
		batch.box(Vector3(wide - 0.006, tall - 0.006, 0.025), Vector3(middle, 0, 0), material)
	batch.box(Vector3(0.014, 0.09, 0.03), Vector3(-side * (wide - 0.03), -tall * 0.05, 0.022), "museum_brass")
	batch.done(node)
	var index := _hinges.size()
	var title: String = door.get("title", "case")
	var pull := handle("Open " + title, Vector3(wide - 0.01, tall, 0.05), Vector3(middle, 0, 0),
			func(_player: Player) -> void: swing_to(index, not _hinges[index].open), node)
	_hinges.append({"node": node, "right": right, "title": title, "handle": pull, "open": false})


## A shut drawer must not let its papers be read through the front.
func _enable_documents(inside: Node3D, on: bool) -> void:
	for paper: Node in inside.find_children("*", "Area3D", true, false):
		(paper as Interactable).enabled = on


func _put(parent: Node3D, thing: Array) -> void:
	match String(thing[0]):
		"model":
			MuseumStores.model(thing[1], parent, Vector3(thing[2], 0.002, thing[3]), thing[4], thing[5])
		"doc":
			var paper := Document.new()
			paper.text = thing[1]
			paper.position = Vector3(thing[2], 0.012, thing[3])
			paper.rotation_degrees.y = thing[4]
			parent.add_child(paper)
		"eggs":
			MuseumStores.eggs(parent, Vector2i(int(thing[1]), int(thing[2])), Vector2.ONE * float(thing[3]), thing[4])
		"box":
			box(Vector3(thing[1], thing[2], thing[3]), Vector3(thing[4], float(thing[2]) / 2.0, thing[5]), thing[6], parent)
		"jar":
			var batch := MuseumStores.Batch.new()
			var random := RandomNumberGenerator.new()
			random.seed = int(float(thing[3]) * 1000.0)
			MuseumStores.jar(batch, thing[1], thing[2], Vector3(thing[3], 0, thing[4]), random)
			batch.done(parent)
		"tag":
			box(Vector3(0.07, 0.0015, 0.032), Vector3(thing[2], 0.004, thing[3]), "#e9e0c8 r0.8", parent)
			words(thing[1], 0.0085, Vector3(thing[2], 0.006, thing[3]), Color("2a2622"), "typed", parent).rotation.x = -PI / 2.0
		"map":
			var sheet := PlaneMesh.new()
			sheet.size = Vector2(thing[1], thing[2])
			sheet.material = Blocks.material("museum_off_world")
			part(sheet, Vector3(0, 0.004, 0), parent)
