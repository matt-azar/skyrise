extends Prop
## The adoption board. Choose a card and take that pet home in a carrier.

const Stock := preload("res://game/props/mall/east16/stock.gd")
const PETS: Array[Dictionary] = [
	{"name": "Pip", "look": "Two blankets, folded over."},
	{"name": "Duchess", "look": "A cushion with a dent in it."},
	{"name": "Biscuit", "look": "A towel and a chewed rope."},
	{"name": "Mr. Hollis", "look": "A blanket covered in gray hair."},
	{"name": "Echo", "look": "It is too dark to see the back."},
	{"name": "No. 57", "look": "Straw, and a dish of water."},
]
const COLUMNS := 3
const CELL := Vector2(0.4, 0.5)
const HINT := "[A] [D]  Look at the cards     [E]  Adopt     [Esc]  Leave"

@export var middle := Vector3(0, 1.6, 0.05)

var chosen := 0
## The names of those who have gone home.
var gone: Array = []

var _station: PropStation
var _frame: Node3D
var _stamps: Array[Label3D] = []


func _ready() -> void:
	remember()
	var cards := Stock.new("pets")
	for i: int in PETS.size():
		var tilt := Basis(Vector3.BACK, sin(i * 2.7) * 0.035)
		cards.put("adopt_%d" % i, Vector3(0.33, 0.44, 0.003), _spot(i), tilt)
		var stamp := words("ADOPTED", 0.075, _spot(i) + Vector3(0, 0.04, 0.006), Color("c0302ae0"), "bold")
		stamp.rotation.z = 0.3
		stamp.visible = false
		_stamps.append(stamp)
	cards.done(self)
	_frame = pivot(_spot(0))
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.38, 0.012, 0.012), Vector3(0, side * 0.236, 0.006), "neon_pink", _frame)
		box(Vector3(0.012, 0.484, 0.012), Vector3(side * 0.184, 0, 0.006), "neon_pink", _frame)
	_frame.visible = false
	_station = station("Read the adoption cards", HINT, Vector3(1.25, 1.05, 0.12), middle, middle + Vector3(0, 0, 1.0), middle)
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: choose(chosen))
	_station.finished.connect(func() -> void: _frame.visible = false)


func capture() -> Dictionary:
	return {"gone": gone}


func restore(state: Dictionary) -> void:
	gone = state.get("gone", [])
	for i: int in PETS.size():
		_stamps[i].visible = PETS[i].name in gone


func choose(i: int) -> void:
	chosen = posmod(i, PETS.size())
	_frame.visible = true
	_frame.position = _spot(chosen)


func adopt() -> void:
	var pet := PETS[chosen]
	var id := String(pet.name)
	if id in gone:
		Captions.say(self, "%s has already been adopted." % id)
		return
	gone.append(id)
	_stamps[chosen].visible = true
	sound("mall_stamp", _spot(chosen), -6.0, 1.2)
	Facts.put("mall_east16.adopted", id)
	get_tree().call_group(&"mall_parrot", &"goodbye")
	var by := _station.player
	_station.leave()
	Hands.of(by).take(_carrier(pet))
	Captions.say(self, "You adopted %s. You can keep the carrier." % id, 5.0)


func _on_pressed(event: InputEvent) -> void:
	if event.is_action_pressed(&"right"):
		choose(chosen + 1)
	elif event.is_action_pressed(&"left"):
		choose(chosen - 1)
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		choose(chosen + COLUMNS)
	elif event.is_action_pressed(&"interact") and _station._armed:
		adopt()


func _spot(i: int) -> Vector3:
	return middle + Vector3((i % COLUMNS - 1) * CELL.x, (0.5 - floorf(float(i) / COLUMNS)) * CELL.y, -0.02)


func _carrier(pet: Dictionary) -> Held:
	var held := Held.new(StringName("pet_carrier:" + String(pet.name)), "Carrier (%s)" % pet.name, Vector3(0.26, 0.26, 0.38))
	held.mass = 4.0
	rounded(Vector3(0.26, 0.1, 0.38), 0.03, Vector3(0, 0.055, 0), "#1f8a86 r0.5", held)
	rounded(Vector3(0.25, 0.13, 0.37), 0.04, Vector3(0, 0.165, 0), "#f4ead8 r0.5", held)
	box(Vector3(0.18, 0.15, 0.01), Vector3(0, 0.12, 0.186), "#0c0c0e r1", held)
	for i: int in 6:
		box(Vector3(0.005, 0.15, 0.005), Vector3(-0.075 + i * 0.03, 0.12, 0.194), "chrome", held)
	tube([Vector3(0, 0.225, -0.07), Vector3(0, 0.265, -0.05), Vector3(0, 0.265, 0.05), Vector3(0, 0.225, 0.07)], 0.01, "#1d1f24 r0.5", held)
	words(String(pet.name).to_upper(), 0.026, Vector3(0, 0.052, 0.192), Color("f4ead8"), "round", held)
	held.pose = Transform3D(Basis(Vector3.UP, 0.5), Vector3(0.24, -0.47, -0.62))
	held.verb = "Look inside"
	held.on_use = func(player: Player) -> void:
		Captions.say(player, String(pet.look))
		Sounds.play(player.camera, "mall_rustle_1", Vector3(0.2, -0.3, -0.4), -12.0)
	return held
