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
	part(SuburbKit.mesh("street/yard", "doghouse"), Vector3.ZERO)
	words(NAME, 0.075, Vector3(0, 0.605, 0.455), Color("#59463f"), "round")
	# Bowl and leash.
	part(SuburbKit.mesh("street/yard", "bowl"), Vector3(0.75, 0.01, 0.5))
	_water = cylinder(0.092, 0.004, Vector3(0.75, 0.075, 0.5), "#86a5b0 r0.02")
	handle("Dog bowl", Vector3(0.32, 0.2, 0.32), Vector3(0.75, 0.08, 0.5), _drink).name = "Bowl"
	part(SuburbKit.mesh("street/yard", "leash"), Vector3(-0.75, 0, 0.55))
	handle("Pick up the leash", Vector3(0.36, 0.16, 0.36), Vector3(-0.75, 0.06, 0.55), func(player: Player) -> void:
		sound("suburb_leash", Vector3(-0.75, 0.1, 0.55), -6.0)
		var held := Held.new(&"suburb_leash", "Leash", Vector3(0.26, 0.06, 0.26))
		part(SuburbKit.mesh("street/yard", "leash"), Vector3.ZERO, held)
		held.verb = "Jingle"
		held.on_use = func(_who: Player) -> void:
			sound("suburb_leash", Vector3.ZERO, -6.0)
			_wait = 1.2 # It barks at the leash.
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
		Captions.say(self, "The bowl is full.")
	elif held != null and float(held.data.get("water", 0.0)) > 0.0:
		held.data["water"] = 0.0
		Hands.of(player).describe()
		sound("glug", Vector3(0.75, 0.1, 0.5), -8.0)
		_fill(true)
	else:
		sound("suburb_drip", Vector3(0.75, 0.1, 0.5), -10.0)
		Captions.say(self, "The bowl is empty. It can be filled with water from a tap.")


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
