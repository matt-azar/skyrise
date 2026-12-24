extends Prop
## A mail room scale. It weighs whatever the player carries.

const FULL := 10.0 # Pounds, once round the dial.
const TOP := 0.215

var item: Held

var _needle: Node3D
var _tray: Node3D
var _handle: Interactable
var _tween: Tween


func _ready() -> void:
	rounded(Vector3(0.26, 0.05, 0.24), 0.012, Vector3(0, 0.025, 0), Lobby.GREEN)
	part(Shapes.prism(PackedVector2Array([Vector2(-0.12, 0), Vector2(0.12, 0), Vector2(0.1, 0.13), Vector2(0.06, 0.155), Vector2(-0.06, 0.155), Vector2(-0.1, 0.13)]), 0.13, Blocks.material(Lobby.GREEN)), Vector3(0, 0.04, -0.01))
	for ring: Array in [[0.074, 0.006, Lobby.BRASS, 0.0], [0.067, 0.004, "#efe9da r0.5", 0.004]]:
		var disk := cylinder(ring[0], ring[1], Vector3(0, 0.112, 0.056 + ring[3]), ring[2])
		disk.rotation.x = PI / 2.0
	for i: int in 40:
		var long := 0.011 if i % 4 == 0 else 0.006
		var tick := box(Vector3(0.0014 if i % 4 == 0 else 0.0008, long, 0.0008), Vector3.ZERO, Lobby.BLACK)
		tick.transform = Transform3D(Basis(Vector3.BACK, -TAU * i / 40.0), Vector3(0, 0.112, 0.0622)) * Transform3D(Basis.IDENTITY, Vector3(0, 0.064 - long / 2.0, 0))
	Lobby.merge(self)
	for i: int in 10:
		var way := Vector2.UP.rotated(TAU * i / 10.0)
		words(str(i), 0.0115, Vector3(way.x * 0.045, 0.112 - way.y * 0.045, 0.063), Color("1c1c1c"), "sign")
	words("POUNDS", 0.007, Vector3(0, 0.094, 0.063), Color("1c1c1c"), "sign")
	_needle = pivot(Vector3(0, 0.112, 0.065))
	box(Vector3(0.0028, 0.068, 0.0012), Vector3(0, 0.022, 0), "#a8261c r0.4", _needle)
	cylinder(0.006, 0.003, Vector3.ZERO, Lobby.BRASS, _needle).rotation.x = PI / 2.0
	_tray = pivot(Vector3(0, TOP, -0.01))
	cylinder(0.012, 0.03, Vector3(0, -0.02, 0), Lobby.STEEL, _tray)
	rounded(Vector3(0.27, 0.008, 0.21), 0.003, Vector3(0, -0.004, 0), Lobby.BRASS, _tray)
	_handle = handle("Use the scale", Vector3(0.29, 0.26, 0.27), Vector3(0, 0.13, 0), _use)


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	if item != null:
		var back := item
		item = null
		_tray.remove_child(back)
		hands.take(back)
		_handle.prompt = "Use the scale"
		_swing(0.0)
	elif hands.item != null:
		item = hands.give()
		_tray.add_child(item)
		item.transform = Transform3D.IDENTITY
		_handle.prompt = "Take " + item.title.to_lower()
		_swing(item.mass * 2.20462)
		Captions.say(self, "%s." % Lobby.pounds(item.mass))
		sound("scale_drop", Vector3(0, TOP, 0), -8.0)
	else: # A push with the hand.
		sound("scale_drop", Vector3(0, TOP, 0), -14.0, 1.2)
		_swing(randf_range(3.0, 7.0), 0.12)
		_tween.tween_callback(func() -> void:
			if item == null:
				_swing(0.0))


## What the needle points at when it settles, in pounds.
func _swing(to: float, seconds := 1.3) -> void:
	if _tween != null:
		_tween.kill()
	var part_round := clampf(to / FULL, 0.0, 0.97)
	_tween = create_tween()
	_tween.tween_property(_needle, "rotation:z", -TAU * part_round, seconds).set_trans(
			Tween.TRANS_ELASTIC if seconds > 0.5 else Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_tween.parallel().tween_property(_tray, "position:y", TOP - 0.012 * part_round, 0.15)


func pounds_shown() -> float:
	return -_needle.rotation.z / TAU * FULL
