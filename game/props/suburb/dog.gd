class_name SuburbDog
extends Prop
## A dog behind a board fence: a house, a bowl, a leash and a bark. The bark
## stops when the player is near enough to look over.

const NAME := "BISCUIT"

@export var hush := 4.6

var full := true

var _water: MeshInstance3D
var _wait := 6.0
var _heard := false


func _ready() -> void:
	remember()
	# The house.
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.03, 0.55, 0.9), Vector3(side * 0.36, 0.3, 0), "#a3cdb4 r0.6")
		var slope := box(Vector3(0.52, 0.03, 1.06), Vector3(side * 0.21, 0.72, 0), "#6d6a72 r0.9")
		slope.rotation.z = -side * 0.62
	box(Vector3(0.72, 0.55, 0.03), Vector3(0, 0.3, -0.44), "#a3cdb4 r0.6")
	box(Vector3(0.72, 0.04, 0.9), Vector3(0, 0.03, 0), "#8d7352 r0.9")
	var front := PackedVector2Array([Vector2(-0.375, 0), Vector2(-0.18, 0), Vector2(-0.18, 0.3)])
	for i: int in range(1, 8):
		var a := PI - PI * i / 8.0
		front.append(Vector2(cos(a) * 0.18, 0.3 + sin(a) * 0.17))
	front.append_array(PackedVector2Array([Vector2(0.18, 0.3), Vector2(0.18, 0), Vector2(0.375, 0), Vector2(0.375, 0.56), Vector2(0, 0.83), Vector2(-0.375, 0.56)]))
	part(Shapes.prism(front, 0.03, Blocks.material("#a3cdb4 r0.6")), Vector3(0, 0.02, 0.44))
	words(NAME, 0.075, Vector3(0, 0.6, 0.458), Color("#59463f"), "round")
	rounded(Vector3(0.6, 0.06, 0.75), 0.03, Vector3(0, 0.08, 0), "#b5483c r0.95")
	# Bowl and leash.
	lathe([Vector2(0.13, 0), Vector2(0.105, 0.075), Vector2(0.095, 0.075), Vector2(0.09, 0.02), Vector2(0, 0.02)], Vector3(0.75, 0.02, 0.5), "#c9d2d6 r0.3 m0.6")
	_water = cylinder(0.092, 0.004, Vector3(0.75, 0.075, 0.5), "#86a5b0 r0.02")
	handle("Dog bowl", Vector3(0.32, 0.2, 0.32), Vector3(0.75, 0.08, 0.5), _drink).name = "Bowl"
	var coil: Array[Vector3] = []
	for i: int in 46:
		var a := i * 0.44
		coil.append(Vector3(cos(a) * (0.1 + 0.002 * i), 0.03 + 0.0012 * i, sin(a) * (0.1 + 0.002 * i)) + Vector3(-0.75, 0, 0.55))
	tube(coil, 0.008, "#8c2f2b r0.7")
	handle("Pick up the leash", Vector3(0.36, 0.16, 0.36), Vector3(-0.75, 0.06, 0.55), func(player: Player) -> void:
		sound("suburb_leash", Vector3(-0.75, 0.1, 0.55), -6.0)
		var held := Held.new(&"suburb_leash", "Leash, warm at one end", Vector3(0.26, 0.06, 0.26))
		var ring: Array[Vector3] = []
		for i: int in 30:
			ring.append(Vector3(cos(i * 0.5) * 0.11, 0.01 + 0.0012 * i, sin(i * 0.5) * 0.11))
		part(Shapes.tube(PackedVector3Array(ring), 0.007, Blocks.material("#8c2f2b r0.7")), Vector3.ZERO, held)
		held.verb = "Jingle"
		held.on_use = func(_who: Player) -> void:
			sound("suburb_leash", Vector3.ZERO, -6.0)
			_wait = 1.2 # It knows that sound.
			_heard = true
		Hands.of(player).take(held)).name = "Leash"
	SuburbTown.of(self).whenever_unseen(self, 25.0, Vector3(0.75, 0.1, 0.5), func() -> void:
		if full and SuburbTown.of(self).distance_to_player(self) > 6.0:
			_fill(false))
	_fill(true)


func capture() -> Variant:
	return full


func restore(state: Variant) -> void:
	_fill(bool(state))


func _drink(player: Player) -> void:
	var held := Hands.of(player).item
	if full:
		sound("ice_drop", Vector3(0.75, 0.1, 0.5), -16.0, 0.8)
		Captions.say(self, "Full, and the water is moving.")
	elif held != null and float(held.data.get("water", 0.0)) > 0.0:
		held.data["water"] = 0.0
		Hands.of(player).describe()
		sound("glug", Vector3(0.75, 0.1, 0.5), -8.0)
		_fill(true)
	else:
		sound("suburb_drip", Vector3(0.75, 0.1, 0.5), -10.0)
		Captions.say(self, "Licked clean. It could use water from a tap.")


func _fill(now: bool) -> void:
	full = now
	_water.visible = now


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	var near := SuburbTown.of(self).distance_to_player(self)
	_wait = randf_range(5.0, 12.0)
	if near > hush and near < 26.0 or _heard:
		sound("suburb_bark", Vector3(0, 0.4, 0), -5.0, randf_range(0.96, 1.04))
	_heard = false
