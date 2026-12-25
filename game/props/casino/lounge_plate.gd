class_name CasinoLoungePlate
extends Node3D
## A plate from the Chuck Wagon on its tray, with everything on it piled one on another.
##
## Flat things steady a pile, soft things add a little lean, and round things roll unless they
## sit in something soft. The taller it is, the less lean it takes before the top comes off.

## Name, inches, how it sits, and what there is to say about it.
const DISHES: Dictionary[String, Array] = {
	"flapjacks": ["flapjacks", 1.3, "flat", "The flapjacks are buttered."],
	"cornbread": ["cornbread", 1.7, "flat", "The cornbread is dense and a little sweet."],
	"steak": ["Salisbury steak", 1.0, "flat", "The steak is covered in brown gravy."],
	"rib": ["prime rib", 0.9, "flat", "The prime rib is rare."],
	"pie": ["pie", 1.6, "flat", "The pie is still warm."],
	"eggs": ["eggs", 0.4, "flat", "The eggs are fresh off the griddle."],
	"mash": ["mashed potatoes", 1.6, "soft", "The mashed potatoes have gravy on them."],
	"chili": ["Fallout chili", 0.8, "soft", "The chili is very hot."],
	"beans": ["wagon beans", 0.8, "soft", "The beans are cooked with molasses."],
	"mac": ["macaroni", 1.2, "soft", "The macaroni is baked with cheese."],
	"slaw": ["slaw", 1.0, "soft", "The slaw is cold and sharp."],
	"jello": ["jello", 2.2, "soft", "The jello tastes of cherry."],
	"corn": ["corn on the cob", 1.5, "round", "The corn is buttered."],
	"chicken": ["fried chicken", 1.8, "round", "The chicken is crisp."],
	"meatballs": ["meatballs", 1.4, "round", "The meatballs are in tomato sauce."],
	"rolls": ["dinner rolls", 1.7, "round", "The roll is warm."],
}
const INCH := 0.0254
## How high each model of food stands.
const MODELS: Dictionary[String, float] = {
	"flapjacks": 0.033, "cornbread": 0.0432, "steak": 0.0254, "rib": 0.0229, "pie": 0.0406, "pie_lemon": 0.0406, "pie_berry": 0.0406, "mash": 0.0406, "chili": 0.0203, "beans": 0.0203,
	"mac": 0.0305, "slaw": 0.0254, "corn": 0.0381, "chicken": 0.0457, "meatballs": 0.0356, "roll": 0.0432,
}
const STEADY := 9.0 ## The lean a low pile takes.
const EACH_INCH := 0.35 ## How much less for each inch.
const LOST := 3 ## How many come off when it goes.

static var _models: Dictionary[String, PackedScene] = {}

var pile: Array[String] = []

var _food: Node3D


func _init() -> void:
	HotelFood.soft(self, Vector3(0.38, 0.012, 0.28), 0.005, Vector3(0, 0.006, 0), "#c8452f r0.4")
	HotelFood.turned(self, [0.0, 0.0, 0.08, 0.0, 0.085, 0.004, 0.13, 0.016, 0.132, 0.019, 0.127, 0.019, 0.086, 0.01, 0.0, 0.01], Vector3(0, 0.012, 0), "#ecdcb6 r0.25")
	HotelFood.turned(self, [0.119, 0.0162, 0.124, 0.0178, 0.124, 0.0186, 0.119, 0.017], Vector3(0, 0.012, 0), "#2fa39b r0.3")
	HotelFood.box(self, Vector3(0.012, 0.003, 0.17), Vector3(0.16, 0.0135, 0), "chrome")
	_food = Node3D.new()
	add_child(_food)


# --- The rules


static func inches(of: Array) -> float:
	var total := 0.0
	for id: String in of:
		total += float(DISHES[id][1])
	return total


static func lean(of: Array) -> float:
	var now := 0.0
	var below := "flat"
	for id: String in of:
		var sits: String = DISHES[id][2]
		match sits:
			"flat":
				now = now * 0.5 + (0.5 if below == "round" else 0.0)
			"soft":
				now += 1.0 if below == "flat" else 2.0
			"round":
				now += 1.0 if below == "soft" else 3.0
		below = sits
	return now


## Below 0, the pile comes down.
static func margin(of: Array) -> float:
	return STEADY - EACH_INCH * inches(of) - lean(of)


static func measure(tall: float) -> String:
	var quarters := roundi(tall * 4.0)
	return "%d%s inches" % [quarters / 4, ["", "¼", "½", "¾"][quarters % 4]]


# --- What it looks like


func set_pile(to: Array) -> void:
	pile.clear()
	for id: Variant in to:
		if DISHES.has(String(id)):
			pile.append(String(id))
	for old: Node in _food.get_children():
		_food.remove_child(old)
		old.free()
	var y := 0.023
	var so_far: Array[String] = []
	for i: int in pile.size():
		var id := pile[i]
		so_far.append(id)
		var tall := float(DISHES[id][1]) * INCH
		var tilt := lean(so_far) * 0.016
		var way := Vector3(cos(0.7), 0, sin(0.7))
		var one := Node3D.new()
		one.position = Vector3(0, y, 0) + way * tilt * y * 0.9 + Vector3(cos(i * 2.4), 0, sin(i * 2.4)) * 0.004
		one.rotation = Vector3(0.0, i * 1.9, 0) + Vector3(sin(0.7), 0, -cos(0.7)) * tilt
		_food.add_child(one)
		draw(one, id, tall)
		y += tall
	CasinoLoungeJoin.join(_food)
	Blocks.light_from_probes(self)


func height() -> float:
	return 0.024 + inches(pile) * INCH


static func draw(to: Node3D, id: String, tall: float) -> void:
	match id:
		"eggs":
			for i: int in 2:
				HotelFood.egg(to, 1.0).position = Vector3(0.045 * (i * 2 - 1), 0, 0.01 * i)
		"jello":
			_jello(to, tall)
		"rolls":
			for i: int in 3:
				var way := TAU * i / 3.0
				var bun := food(to, "roll", tall)
				bun.position = Vector3(cos(way) * 0.036, 0, sin(way) * 0.036)
				bun.rotation.y = i * 1.9
		_:
			food(to, id, tall)


## One of the models of food, as high as asked. They are kept, as the buffet and the plates share them.
static func food(to: Node3D, id: String, tall: float, wide := 1.0) -> Node3D:
	if not _models.has(id):
		_models[id] = load("res://art/models/food_%s/food_%s.gltf" % [id, id]) as PackedScene
	var made := _models[id].instantiate() as Node3D
	made.scale = Vector3(wide, tall / float(MODELS[id]), wide)
	to.add_child(made)
	return made


static func _jello(to: Node3D, tall: float) -> void:
	HotelFood.turned(to, [0.0, 0.0, 0.07, 0.0, 0.066, tall * 0.34, 0.056, tall * 0.36, 0.052, tall * 0.68, 0.04, tall * 0.7, 0.034, tall, 0.0, tall], Vector3.ZERO, "#ff3a2a r0.08 g0.35 a0.82", 10)
	HotelFood.ball(to, Vector3.ONE * 0.016, Vector3(0, tall, 0), "#fff4e0 r0.6", 8)


# --- In the hands


static func in_hand(player: Player) -> Held:
	var held := Hands.of(player).item
	return held if held != null and held.id == &"buffet_plate" else null


static func hold(player: Player, with: Array = []) -> Held:
	var held := Held.new(&"buffet_plate", "Plate", Vector3(0.36, 0.05, 0.27))
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.12, 0)), Vector3(0.1, -0.4, -0.62))
	var plate := CasinoLoungePlate.new()
	plate.name = "Plate"
	held.add_child(plate)
	held.verb = "Eat"
	held.on_use = func(by: Player) -> void:
		if by.seat == null:
			Captions.say(by, "Sit down at a table to eat.")
			return
		eat(by, plate)
		_describe(by, held)
	plate.set_pile(with)
	Hands.of(player).take(held)
	_describe(player, held)
	return held


static func plate_of(held: Held) -> CasinoLoungePlate:
	return held.get_node(^"Plate") as CasinoLoungePlate


static func _describe(player: Player, held: Held) -> void:
	var plate := plate_of(held)
	held.title = "Empty plate" if plate.pile.is_empty() else "Plate, " + measure(inches(plate.pile))
	held.verb = "" if plate.pile.is_empty() else "Eat"
	held.size = Vector3(0.36, 0.05 + plate.height(), 0.27)
	Hands.of(player).describe()


## Puts a helping on the plate the player carries, or says why not. True if it stayed there.
static func add(player: Player, id: String, from: Node3D) -> bool:
	var held := in_hand(player)
	if held == null:
		Captions.say(from, "Take a plate first. They are at the left end of the wagon.")
		return false
	var plate := plate_of(held)
	if plate.pile.has(id):
		Captions.say(from, "You already have a helping of that on this plate.")
		return false
	var next: Array[String] = plate.pile.duplicate()
	next.append(id)
	Sounds.play(player.camera, "casino_lounge_scoop", Vector3(0, -0.3, -0.4), -4.0, randf_range(0.9, 1.1))
	if margin(next) < 0.0:
		next.resize(maxi(next.size() - LOST, 0))
		plate.set_pile(next)
		Sounds.play(player.camera, "casino_lounge_topple", Vector3(0, -0.3, -0.4), 0.0)
		Captions.say(from, "The top of the pile falls off. %s are left." % measure(inches(next)) if not next.is_empty() else "Everything falls off the plate.")
		_describe(player, held)
		return false
	plate.set_pile(next)
	_describe(player, held)
	var name: String = DISHES[id][0]
	var left := margin(next)
	Captions.say(from, "%s. %s" % [name.left(1).to_upper() + name.substr(1), "The pile is leaning. Something flat would steady it." if left < 1.2 else "The pile shifts." if left < 2.5 else measure(inches(next)) + "."], 3.0)
	return true


## Eats what is on top. False if there is nothing left.
static func eat(player: Player, plate: CasinoLoungePlate) -> bool:
	if plate.pile.is_empty():
		return false
	var next: Array[String] = plate.pile.duplicate()
	var id: String = next.pop_back()
	Sounds.play(player.camera, "casino_lounge_jiggle" if id == "jello" else "crunch" if id in ["chicken", "corn", "slaw"] else "bite", Vector3(0, -0.1, -0.3), -10.0)
	plate.set_pile(next)
	var book := Casino.book(player, "lounge")
	book["eaten"] = int(book.get("eaten", 0)) + 1
	Captions.say(player, String(DISHES[id][3]) + (" The plate is empty." if next.is_empty() else ""))
	return true
