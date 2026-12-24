class_name HospitalChildrenScale
extends HospitalChildrenProp
## The nursery's scale. It weighs whatever is laid in its pan, in pounds and ounces.
## The origin is where it stands on a table. The dial faces +Z.

const DIAL := Vector3(0, 0.12, 0.115)
const PAN := 0.27
const FULL := 12.0 # Pounds in one turn.

var pounds := 0.0

var _pan: Node3D
var _needle: Node3D
var _item: Held
var _hold: Interactable
var _shown := 0.0
var _speed := 0.0


func _ready() -> void:
	var enamel := "#ece9de r0.22"
	rounded(Vector3(0.24, 0.03, 0.22), 0.012, Vector3(0, 0.02, 0), "#17307f r0.22")
	rounded(Vector3(0.2, 0.2, 0.17), 0.045, Vector3(0, 0.125, 0.012), enamel)
	var rim := lathe([Vector2(0.07, 0), Vector2(0.083, 0), Vector2(0.083, 0.012), Vector2(0.077, 0.018), Vector2(0.072, 0.014)], DIAL + Vector3(0, 0, -0.018), "#b9bcbc r0.28 m0.85")
	rim.rotation.x = PI / 2.0
	var face := cylinder(0.073, 0.004, DIAL + Vector3(0, 0, -0.012), "#f6f1e2 r0.5")
	face.rotation.x = PI / 2.0
	for i: int in 48:
		var angle := TAU * i / 48.0
		var long := 0.011 if i % 4 == 0 else 0.005
		var tick := box(Vector3(0.0011 if i % 4 else 0.002, long, 0.0006), DIAL + Vector3(sin(angle), cos(angle), 0) * (0.066 - long / 2.0) + Vector3(0, 0, -0.0095), "#2a2622")
		tick.rotation.z = -angle
		if i % 8 == 0:
			var number := words(str(i / 4), 0.014, DIAL + Vector3(sin(angle), cos(angle), 0) * 0.046 + Vector3(0, 0, -0.009), INK, "serif_bold")
			number.visibility_range_end = 4.0
	words("HONEST WEIGHT", 0.0065, DIAL + Vector3(0, -0.022, -0.009), Color("8c2f22"), "sign").visibility_range_end = 3.0
	_needle = pivot(DIAL + Vector3(0, 0, -0.007))
	box(Vector3(0.0022, 0.062, 0.001), Vector3(0, 0.022, 0), "#8c2f22 r0.4", _needle)
	cylinder(0.005, 0.004, Vector3.ZERO, "#8c2f22 r0.4", _needle).rotation.x = PI / 2.0
	_pan = pivot(Vector3(0, PAN, 0))
	cylinder(0.014, 0.06, Vector3(0, -0.03, 0), "#b9bcbc r0.28 m0.85", _pan)
	part(Shapes.lathe(PackedVector2Array([Vector2(0, 0.0), Vector2(0.16, 0.004), Vector2(0.21, 0.03), Vector2(0.235, 0.07), Vector2(0.24, 0.072), Vector2(0.232, 0.074), Vector2(0.204, 0.036), Vector2(0.156, 0.01), Vector2(0, 0.006)]), Blocks.material(enamel), 28, Vector2(0.72, 1.0)), Vector3.ZERO, _pan).rotation.y = PI / 2.0
	_hold = handle("Weigh something", Vector3(0.46, 0.2, 0.34), Vector3(0, PAN + 0.08, 0), _use)
	set_process(false)


func _use(by: Player) -> void:
	var hands := Hands.of(by)
	if _item != null:
		var back := _item
		_item = null
		_pan.remove_child(back)
		hands.take(back)
		pounds = 0.0
		_hold.prompt = "Weigh something"
	elif hands.item != null:
		_item = hands.give()
		_pan.add_child(_item)
		_item.transform = Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(0, 0.008, 0))
		pounds = float(_item.data.get("pounds", _item.mass * 2.2))
		_hold.prompt = "Pick up the " + _item.title.to_lower()
		var id := String(_item.id)
		if id.begins_with(HospitalChildrenBassinet.KIND + ":"):
			say(String(HospitalChildrenBassinet.about(id.get_slice(":", 1)).weighed))
		else:
			say("%s. %s" % [_item.title, spelled(pounds)])
	else:
		_speed += 2.0
		say("You press the pan. Your hand weighs whatever you like.")
	sound(P + "scale", Vector3(0, PAN, 0), -8.0)
	set_process(true)


static func spelled(weight: float) -> String:
	var ounces := roundi(weight * 16.0)
	return ("%d lb %d oz." % [ounces / 16, ounces % 16]) if ounces >= 16 else "%d oz." % ounces


func _process(delta: float) -> void: # The needle swings before it settles.
	_speed += ((pounds - _shown) * 60.0 - _speed * 5.0) * delta
	_shown += _speed * delta
	_needle.rotation.z = -_shown / FULL * TAU
	_pan.position.y = PAN - 0.004 * clampf(_shown, -1.0, 4.0)
	if absf(_speed) < 0.004 and absf(pounds - _shown) < 0.004:
		set_process(false)
