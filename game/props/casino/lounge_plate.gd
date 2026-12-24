class_name CasinoLoungePlate
extends Node3D
## A plate from the Chuck Wagon on its tray, with everything on it piled one on another.
##
## Flat things steady a pile, soft things add a little lean, and round things roll unless they
## sit in something soft. The taller it is, the less lean it takes before the top comes off.

## Name, inches, how it sits, and what there is to say about it.
const DISHES: Dictionary[String, Array] = {
	"flapjacks": ["flapjacks", 1.3, "flat", "Three deep, and the butter found its own way."],
	"cornbread": ["cornbread", 1.7, "flat", "Square, yellow and structural."],
	"steak": ["Salisbury steak", 1.0, "flat", "It has never been to Salisbury."],
	"rib": ["prime rib", 0.9, "flat", "You carved it. It tastes like credit."],
	"pie": ["pie", 1.6, "flat", "The case turned all night for this."],
	"eggs": ["eggs", 0.4, "flat", "Fresh off the griddle."],
	"mash": ["mashed potatoes", 1.6, "soft", "With a lake in it. The lake is gravy."],
	"chili": ["Fallout chili", 0.8, "soft", "It glows a little, going down."],
	"beans": ["wagon beans", 0.8, "soft", "Trail food, from a very short trail."],
	"mac": ["macaroni", 1.2, "soft", "Orange in a way nature gave up on."],
	"slaw": ["slaw", 1.0, "soft", "The vegetable. You have done your duty."],
	"jello": ["jello", 2.2, "soft", "It left before you could chew."],
	"corn": ["corn on the cob", 1.5, "round", "Left to right, like a typewriter."],
	"chicken": ["fried chicken", 1.8, "round", "The crunch turns no heads. No heads."],
	"meatballs": ["meatballs", 1.4, "round", "Atomic size. That is what the card says."],
	"rolls": ["dinner rolls", 1.7, "round", "Warm. They are always warm."],
}
const INCH := 0.0254
const STEADY := 9.0 ## The lean a low pile takes.
const EACH_INCH := 0.35 ## How much less for each inch.
const LOST := 3 ## How many come off when it goes.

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
		"flapjacks":
			for i: int in 3:
				HotelFood.disc(to, 0.088 - 0.004 * (i % 2), tall / 3.0 - 0.001, Vector3(0.004 * i, tall * (i + 0.5) / 3.0, 0), "#d09a4e r0.8" if i % 2 == 0 else "#b87f3a r0.8")
			HotelFood.soft(to, Vector3(0.024, 0.008, 0.024), 0.003, Vector3(0.01, tall + 0.002, 0), "#f8e08a r0.4")
		"cornbread":
			HotelFood.soft(to, Vector3(0.12, tall, 0.12), 0.007, Vector3(0, tall / 2.0, 0), "#e2b04a r0.9")
			HotelFood.soft(to, Vector3(0.116, 0.004, 0.116), 0.002, Vector3(0, tall - 0.0005, 0), "#b8762c r0.8")
		"steak":
			HotelFood.ball(to, Vector3(0.17, tall * 1.1, 0.125), Vector3(0, tall / 2.0, 0), "#5e3420 r0.6")
			HotelFood.ball(to, Vector3(0.125, 0.008, 0.085), Vector3(0, tall, 0), "#8a5630 r0.25", 12)
		"rib":
			HotelFood.soft(to, Vector3(0.18, tall, 0.13), 0.01, Vector3(0, tall / 2.0, 0), "#7a4a30 r0.6")
			HotelFood.soft(to, Vector3(0.155, tall + 0.002, 0.105), 0.01, Vector3(0, tall / 2.0, 0), "#b85a50 r0.45")
		"pie":
			_wedge(to, 0.15, tall, "#a81c2a r0.3", "#d8a050 r0.85")
		"eggs":
			for i: int in 2:
				HotelFood.egg(to, 1.0).position = Vector3(0.045 * (i * 2 - 1), 0, 0.01 * i)
		"mash":
			HotelFood.turned(to, [0.0, 0.0, 0.085, 0.0, 0.09, tall * 0.3, 0.07, tall * 0.8, 0.045, tall, 0.03, tall * 0.82, 0.0, tall * 0.8], Vector3.ZERO, "#f2e6bc r0.8", 14)
			HotelFood.disc(to, 0.034, 0.002, Vector3(0, tall * 0.88, 0), "#7a4a22 r0.2")
		"chili", "beans":
			var hot := id == "chili"
			HotelFood.ball(to, Vector3(0.17, tall * 1.7, 0.16), Vector3(0, tall * 0.4, 0), "#8e2a14 r0.35 g0.25" if hot else "#6a3418 r0.35", 14)
			for i: int in 11:
				HotelFood.ball(to, Vector3(0.018, 0.011, 0.012), Vector3(cos(i * 2.4) * 0.016 * sqrt(i), tall * (1.18 - 0.03 * i), sin(i * 2.4) * 0.016 * sqrt(i)), "#c0502a r0.3" if hot else "#a8683a r0.3", 7)
		"mac":
			HotelFood.ball(to, Vector3(0.16, tall * 1.3, 0.15), Vector3(0, tall * 0.4, 0), "#e88a1c r0.4", 12)
			for i: int in 14:
				var tube := HotelFood.mesh(to, Shapes.tube(PackedVector3Array([Vector3(-0.012, 0, 0), Vector3(0, 0.006, 0), Vector3(0.012, 0, 0)]), 0.0055, Blocks.material("#f4a83a r0.4"), 6), Vector3(cos(i * 2.4) * 0.017 * sqrt(i), tall * (1.0 - 0.035 * i), sin(i * 2.4) * 0.017 * sqrt(i)))
				tube.rotation = Vector3(i, i * 1.7, 0)
		"slaw":
			HotelFood.ball(to, Vector3(0.15, tall * 1.3, 0.14), Vector3(0, tall * 0.4, 0), "#dfe6b4 r0.6", 12)
			for i: int in 14:
				HotelFood.box(to, Vector3(0.034, 0.002, 0.004), Vector3(cos(i * 2.4) * 0.015 * sqrt(i), tall * (1.03 - 0.03 * i), sin(i * 2.4) * 0.015 * sqrt(i)), ["#eef0cc r0.6", "#a8c878 r0.6", "#e07a34 r0.6"][i % 3]).rotation = Vector3(0.3 * sin(i), i, 0.3 * cos(i))
		"jello":
			_jello(to, tall)
		"corn":
			for i: int in 2:
				var cob := HotelFood.ball(to, Vector3(0.19, tall * 0.95, tall * 0.95), Vector3(0, tall / 2.0, 0.03 * (i * 2 - 1)), "#f2c83a r0.45", 14)
				cob.rotation.y = 0.1
				HotelFood.ball(to, Vector3(0.02, 0.012, 0.018), Vector3(0.02, tall * 0.95, 0.03 * (i * 2 - 1)), "#f8e8a8 r0.3", 8)
		"chicken":
			for i: int in 3:
				var way := TAU * i / 3.0
				var leg := Node3D.new()
				leg.position = Vector3(cos(way) * 0.03, tall / 2.0, sin(way) * 0.03)
				leg.rotation.y = -way
				to.add_child(leg)
				HotelFood.ball(leg, Vector3(0.075, tall * 0.95, 0.052), Vector3.ZERO, "#b06a24 r0.85", 9)
				HotelFood.bar(leg, [Vector3(0.03, 0, 0), Vector3(0.075, 0.004, 0)], 0.006, "#efe6cc r0.6")
		"meatballs":
			for i: int in 5:
				var way := TAU * i / 5.0
				HotelFood.ball(to, Vector3.ONE * tall, Vector3(cos(way) * 0.045, tall / 2.0, sin(way) * 0.045), "#6a2f18 r0.4", 10)
			HotelFood.disc(to, 0.08, 0.004, Vector3(0, 0.003, 0), "#a02a14 r0.25")
		"rolls":
			for i: int in 3:
				var way := TAU * i / 3.0
				HotelFood.ball(to, Vector3(0.078, tall, 0.078), Vector3(cos(way) * 0.036, tall / 2.0, sin(way) * 0.036), "#d49a4a r0.7", 12)


static func _wedge(to: Node3D, size: float, tall: float, filling: String, crust: String) -> void:
	for layer: Array in [[0.0, 0.2, crust, 1.0], [0.2, 0.8, filling, 0.97], [0.8, 1.0, crust, 1.0]]:
		var points := PackedVector2Array([Vector2.ZERO])
		for i: int in 6:
			points.append(Vector2.from_angle(1.0 * (i / 5.0) - 0.5) * size * layer[3])
		var piece := HotelFood.mesh(to, Shapes.prism(points, tall * (layer[1] - layer[0]), Blocks.material(layer[2])), Vector3(-size * 0.5, tall * (layer[0] + layer[1]) / 2.0, 0))
		piece.rotation.x = -PI / 2.0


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
			Captions.say(by, "Find a chair first. Gus had rules.")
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
		Captions.say(from, "Take a plate first. They are at the start of the line.")
		return false
	var plate := plate_of(held)
	if plate.pile.has(id):
		Captions.say(from, "One helping of each to a plate. Plates are free.")
		return false
	var next: Array[String] = plate.pile.duplicate()
	next.append(id)
	Sounds.play(player.camera, "casino_lounge_scoop", Vector3(0, -0.3, -0.4), -4.0, randf_range(0.9, 1.1))
	if margin(next) < 0.0:
		next.resize(maxi(next.size() - LOST, 0))
		plate.set_pile(next)
		Sounds.play(player.camera, "casino_lounge_topple", Vector3(0, -0.3, -0.4), 0.0)
		Captions.say(from, "The top comes off. Under it, %s still stand." % measure(inches(next)) if not next.is_empty() else "All of it goes. The plate is fine.")
		_describe(player, held)
		return false
	plate.set_pile(next)
	_describe(player, held)
	var name: String = DISHES[id][0]
	var left := margin(next)
	Captions.say(from, "%s. %s" % [name.left(1).to_upper() + name.substr(1), "It is leaning. Something flat would help." if left < 1.2 else "The pile shifts." if left < 2.5 else measure(inches(next)) + "."], 3.0)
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
	Captions.say(player, String(DISHES[id][3]) + (" That's the plate. There is always another." if next.is_empty() else ""))
	return true
