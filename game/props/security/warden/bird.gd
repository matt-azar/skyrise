extends Prop
## A clockwork bird in a cage. Its key is in the safe.

const FACT := "security.bird_key"
const PERCH := Vector3(0, 1.2, 0)

var has_key := false
var is_singing := false

var _bird: Node3D
var _beak: Node3D
var _tail: Node3D
var _key: Node3D
var _handle: Interactable
var _time := 0.0


func _ready() -> void:
	remember()
	words("PLEASE WIND ONCE", 0.013, Vector3(0, 1.11, 0.181), Color("1c1408"), "serif_bold")
	tube([Vector3(-0.15, 1.19, 0), Vector3(0.15, 1.19, 0)], 0.005, "pent_walnut")
	_bird = pivot(PERCH)
	_bird.rotation.y = 0.5
	var tin := "#3f8a8a r0.3 m0.5"
	part(Shapes.sphere(Vector3(0.062, 0.07, 0.1), Blocks.material(tin)), Vector3(0, 0.045, 0), _bird)
	part(Shapes.sphere(Vector3(0.05, 0.05, 0.06), Blocks.material("#d8a03a r0.3 m0.5")), Vector3(0, 0.04, 0.026), _bird)
	ball(0.026, Vector3(0, 0.095, 0.034), tin, _bird)
	for side: float in [-1.0, 1.0]:
		ball(0.0045, Vector3(side * 0.02, 0.101, 0.047), "#101010 r0.1", _bird)
		var wing := part(Shapes.sphere(Vector3(0.012, 0.045, 0.08), Blocks.material("#2c5f68 r0.3 m0.5")), Vector3(side * 0.031, 0.05, -0.012), _bird)
		wing.rotation.x = -0.35
		cylinder(0.002, 0.02, Vector3(side * 0.012, 0.004, 0.01), "hotel_brass", _bird)
	_beak = pivot(Vector3(0, 0.094, 0.057), _bird)
	for upper: float in [-1.0, 1.0]:
		part(Shapes.sphere(Vector3(0.01, 0.006, 0.026), Blocks.material("hotel_brass")), Vector3(0, upper * 0.0025, 0.008), _beak if upper < 0.0 else _bird).position += Vector3.ZERO if upper < 0.0 else Vector3(0, 0.094, 0.057)
	_tail = pivot(Vector3(0, 0.04, -0.045), _bird)
	box(Vector3(0.024, 0.005, 0.07), Vector3(0, 0, -0.03), "#2c5f68 r0.3 m0.5", _tail)
	_key = pivot(Vector3(0, 0.05, -0.052), _bird)
	(load("res://game/props/security/warden/safe.gd") as GDScript).call(&"make_key", _key)
	_key.scale = Vector3.ONE * 0.6
	_handle = handle("Wind the bird", Vector3(0.38, 0.5, 0.38), Vector3(0, 1.3, 0), _wind)
	set_process(false)
	has_key = Facts.has(FACT)
	_key.visible = has_key


func _wind(player: Player) -> void:
	if is_singing:
		Captions.say(self, "The bird is still singing.")
		return
	if not has_key:
		if not Hands.has(self, "warden_bird_key"):
			Captions.say(self, "The bird needs its brass key.")
			sound("click", PERCH, -14.0, 1.8)
			return
		Hands.of(player).discard()
		has_key = true
		_key.show()
		Facts.put(FACT)
	sing()


func sing() -> void:
	is_singing = true
	sound("security_warden_wind", PERCH, -10.0)
	create_tween().tween_property(_key, "rotation:z", _key.rotation.z + TAU * 1.5, 0.9)
	await get_tree().create_timer(1.1, false).timeout
	if not is_inside_tree():
		return
	sound("security_warden_bird", PERCH, -6.0)
	_time = 0.0
	set_process(true)


func _process(delta: float) -> void:
	_time += delta
	var beat := absf(sin(_time * 11.0)) * (0.4 + 0.6 * absf(sin(_time * 1.7)))
	_beak.rotation.x = beat * 0.6
	_tail.rotation.x = -beat * 0.35
	_bird.rotation.y = 0.5 + sin(_time * 1.3) * 0.7
	_key.rotation.z -= delta * 2.0
	if _time > 6.3:
		set_process(false)
		is_singing = false
		_beak.rotation.x = 0.0
		_tail.rotation.x = 0.0


func capture() -> bool:
	return has_key


func restore(state: Variant) -> void:
	has_key = bool(state)
	_key.visible = has_key
