extends Prop
## Lower the basket, wait for the bell, lift it, take the fries.

const COOK := 9.0

var _basket: Node3D
var _use: Interactable
var _oil: AudioStreamPlayer3D
var _fries: Array[Node3D] = []
var _down := false
var _cooked := 0.0


func _ready() -> void:
	cylinder(0.001, 0.001, Vector3(0, 0.5, 0), "chrome")
	box(Vector3(0.36, 0.01, 0.42), Vector3(0, 0.84, 0.05), "#b87a18 r0.05")
	_basket = pivot(Vector3(0, 0.98, 0.05))
	for i: int in 7:
		tube([Vector3(-0.13 + i * 0.043, 0.06, -0.16), Vector3(-0.13 + i * 0.043, -0.06, -0.15), Vector3(-0.13 + i * 0.043, -0.06, 0.15), Vector3(-0.13 + i * 0.043, 0.06, 0.16)], 0.002, "chrome", _basket)
	tube([Vector3(-0.14, 0.06, -0.16), Vector3(0.14, 0.06, -0.16), Vector3(0.14, 0.06, 0.16), Vector3(-0.14, 0.06, 0.16), Vector3(-0.14, 0.06, -0.16)], 0.004, "chrome", _basket)
	tube([Vector3(0, 0.06, 0.16), Vector3(0, 0.1, 0.24), Vector3(0, 0.11, 0.36)], 0.011, "#202226 r0.5", _basket)
	for i: int in 34:
		var fry := box(Vector3(0.009, 0.009, 0.08), Vector3(sin(i * 5.1) * 0.1, -0.045 + 0.012 * (i % 5), cos(i * 3.7) * 0.1), "#f4e0a8 r0.7", _basket)
		fry.rotation.y = i * 1.3
		_fries.append(fry)
	_oil = loop("loop_sizzle", Vector3(0, 0.9, 0), -8.0, 14.0)
	_use = handle("Lower the basket", Vector3(0.42, 0.4, 0.5), Vector3(0, 1.0, 0.1), _press)


func _press(player: Player) -> void:
	if _down:
		_down = false
		_oil.stop()
		_move(0.98)
		if _cooked < COOK:
			Captions.say(self, "The fries are undercooked.")
		_use.prompt = "Take the fries"
	elif _cooked > 0.0:
		var good := _cooked >= COOK and _cooked < COOK * 2.5
		Hands.of(player).take(FoodCourt.tray("fries", 58))
		Captions.say(self, "The fries are done." if good else "The fries are overcooked.")
		_cooked = 0.0
		_tint()
		_use.prompt = "Lower the basket"
	else:
		_down = true
		_oil.play()
		_move(0.88)
		_use.prompt = "Lift the basket"


func _move(height: float) -> void:
	create_tween().tween_property(_basket, "position:y", height, 0.4).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	if not _down:
		return
	if _cooked < COOK and _cooked + delta >= COOK:
		sound("order_bell", Vector3(0, 1.1, 0), -8.0)
	_cooked += delta
	_basket.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.01
	_tint()


func _tint() -> void:
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color("f4e0a8").lerp(Color("e0a038"), clampf(_cooked / COOK, 0, 1)).lerp(Color("3a2010"), clampf(_cooked / COOK - 1.5, 0, 1))
	skin.roughness = 0.6
	for fry: Node3D in _fries:
		(fry as MeshInstance3D).material_override = skin
