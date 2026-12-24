class_name CasinoLoungeBuffet
extends Prop
## The Chuck Wagon's steam table: plates at the west end, eleven dishes under a wagon top,
## and a joint of beef to carve at the east end. Everything goes on the plate in your hands.
##
## The origin is on the floor under the middle, and guests stand at +Z.

const TOP := 0.92
const COLUMNS := 5
const PITCH := 0.68
const WEST := -1.72 ## The first pan, from the origin.
const PANS: Array[String] = ["mash", "chili", "beans", "mac", "slaw", "flapjacks", "steak", "chicken", "meatballs", "corn"]
const PAPER: Dictionary[String, String] = {"mash": "MASHED POTATOES", "chili": "FALLOUT CHILI", "beans": "WAGON BEANS", "mac": "MACARONI", "slaw": "SLAW", "flapjacks": "FLAPJACKS", "steak": "SALISBURY STEAK", "chicken": "FRIED CHICKEN", "meatballs": "ATOMIC MEATBALLS", "corn": "CORN ON THE COB"}

var served := 0

var _spoons: Dictionary[String, Node3D] = {}
var _food: Node3D ## What lies still, drawn as one.
var _knife: Node3D
var _carving := false


func _ready() -> void:
	remember()
	_food = pivot(Vector3.ZERO)
	for i: int in PANS.size():
		_fill(PANS[i], Vector3(WEST + (i % COLUMNS) * PITCH, TOP, -0.17 if i < COLUMNS else 0.17))
		if i % 4 == 3:
			await FloorManager.breathe(self)
	for i: int in 3:
		HotelFood.steam(self, Vector3(WEST + (0.5 + i * 1.5) * PITCH, TOP + 0.08, 0), 0.3, 9, 0.16)
	# Cornbread and rolls on the ledge.
	for i: int in 2:
		var id: String = ["cornbread", "rolls"][i]
		var at := Vector3(1.78, TOP + 0.02, 0.17 - 0.34 * i)
		for j: int in 3:
			var one := pivot(at + Vector3(0.1 * (j - 1), 0.012 + 0.012 * (j % 2), 0.02 * (j - 1)), _food)
			one.rotation.y = j * 0.8
			one.scale = Vector3.ONE * 0.75
			CasinoLoungePlate.draw(one, id, float(CasinoLoungePlate.DISHES[id][1]) * CasinoLoungePlate.INCH)
		handle("Serve yourself some %s" % CasinoLoungePlate.DISHES[id][0], Vector3(0.4, 0.14, 0.3), at + Vector3(0, 0.05, 0), func(player: Player) -> void: serve(player, id))
	_build_plates()
	_build_joint()
	CasinoLoungeJoin.join(_food, 30.0)
	Blocks.light_from_probes(self)


func capture() -> Variant:
	return {"served": served}


func restore(state: Variant) -> void:
	served = int(state.get("served", 0))


## A pan of something, heaped, with its card and spoon.
func _fill(id: String, at: Vector3) -> void:
	var heap := pivot(at + Vector3(0, 0.014, 0), _food)
	var tall := float(CasinoLoungePlate.DISHES[id][1]) * CasinoLoungePlate.INCH
	for i: int in 3:
		var one := pivot(Vector3(0.16 * (i - 1), 0, 0.012 * (i % 2)), heap)
		one.rotation.y = i * 1.3
		one.scale = Vector3(1.05, 1.0, 1.1)
		CasinoLoungePlate.draw(one, id, tall)
	var spoon := pivot(at + Vector3(0.13, 0.05, 0.02))
	spoon.rotation = Vector3(-0.5, 0.3, -0.5)
	cylinder(0.006, 0.24, Vector3(0, 0.12, 0), "chrome", spoon)
	_spoons[id] = spoon
	handle("Serve yourself some %s" % CasinoLoungePlate.DISHES[id][0], Vector3(0.58, 0.14, 0.31), at + Vector3(0, 0.05, 0), func(player: Player) -> void: serve(player, id))
	var front := at.z > 0.0
	var card := words(PAPER[id], 0.026, Vector3(at.x, (0.862 if front else TOP + 0.415), 0.424 if front else 0.222), Color("7c1e26"), "sign")
	card.visibility_range_end = 5.0


func serve(player: Player, id: String) -> void:
	if _spoons.has(id):
		var spoon := _spoons[id]
		var tween := create_tween()
		tween.tween_property(spoon, "rotation:x", 0.35, 0.18)
		tween.tween_property(spoon, "rotation:x", -0.5, 0.25)
	if CasinoLoungePlate.add(player, id, self):
		served += 1


func _build_plates() -> void:
	for i: int in 9:
		var plate := pivot(Vector3(-2.36, TOP + 0.01 + 0.012 * i, -0.08), _food)
		HotelFood.turned(plate, [0.0, 0.0, 0.08, 0.0, 0.085, 0.004, 0.13, 0.016, 0.132, 0.019, 0.127, 0.019, 0.086, 0.01, 0.0, 0.01], Vector3.ZERO, "#ecdcb6 r0.25", 20)
	for i: int in 5:
		rounded(Vector3(0.38, 0.01, 0.28), 0.004, Vector3(-2.36, TOP + 0.006 + 0.012 * i, 0.25), "#c8452f r0.4", _food)
	handle("Take a tray and a plate", Vector3(0.46, 0.24, 0.72), Vector3(-2.36, TOP + 0.1, 0.05), func(player: Player) -> void:
		if CasinoLoungePlate.in_hand(player) != null:
			Captions.say(self, "You have one. Fill it, then come back for another.")
			return
		CasinoLoungePlate.hold(player)
		sound("hotel_china", Vector3(-2.36, TOP, 0), -6.0)
		Captions.say(self, "Take all you want. Eat all you take."))


## The joint, on its board under a lamp.
func _build_joint() -> void:
	var at := Vector3(2.42, TOP, 0.0)
	rounded(Vector3(0.46, 0.03, 0.5), 0.01, at + Vector3(0, 0.015, 0), "maple")
	var beef := part(Shapes.sphere(Vector3(0.3, 0.2, 0.22), Blocks.material("#5a2c1a r0.6"), 20), at + Vector3(-0.03, 0.12, -0.05))
	beef.visibility_range_end = 0.0
	var face := cylinder(0.082, 0.006, at + Vector3(0.082, 0.12, -0.05), "#c06058 r0.4")
	face.rotation.z = PI / 2.0
	var fat := cylinder(0.092, 0.004, at + Vector3(0.08, 0.12, -0.05), "#efd8b0 r0.5")
	fat.rotation.z = PI / 2.0
	_knife = pivot(at + Vector3(0.12, 0.045, 0.16))
	_knife.rotation = Vector3(PI / 2.0, 0.4, 0)
	box(Vector3(0.004, 0.028, 0.24), Vector3(0, 0, -0.1), "chrome", _knife)
	rounded(Vector3(0.018, 0.026, 0.11), 0.006, Vector3(0, 0, 0.07), "#17130f r0.5", _knife)
	handle("Carve yourself a slice", Vector3(0.46, 0.34, 0.5), at + Vector3(0, 0.17, 0), carve)


func carve(player: Player) -> void:
	if _carving:
		return
	if CasinoLoungePlate.in_hand(player) == null:
		CasinoLoungePlate.add(player, "rib", self)
		return
	_carving = true
	var home := _knife.transform
	var over := Transform3D(Basis.IDENTITY, Vector3(2.42 + 0.075, TOP + 0.25, 0.0))
	var tween := create_tween()
	tween.tween_property(_knife, "transform", over, 0.25)
	tween.tween_callback(sound.bind("casino_lounge_slice", over.origin, -2.0))
	tween.tween_method(func(along: float) -> void:
		_knife.position = over.origin + Vector3(0, -0.2 * along, 0.06 * sin(along * 18.0)), 0.0, 1.0, 0.75)
	tween.tween_property(_knife, "transform", home, 0.25)
	tween.tween_callback(func() -> void:
		_carving = false
		serve(player, "rib"))
