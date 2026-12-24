extends PenthouseKitchenProp
## A stand mixer with a bowl of cream in it.

const SPEEDS: Array[float] = [0.0, 5.0, 9.0, 15.0]

var speed := 0
## 0 is cream, 1 is whipped, and past 1.6 it is butter.
var whipped := 0.0

var _whisk: Node3D
var _spin: Node3D
var _cream: MeshInstance3D
var _paint: StandardMaterial3D
var _knob: Node3D
var _switch: Interactable
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_whisk = pivot(Vector3(0, 0, 0.1))
	_spin = pivot(Vector3(0.02, 0.2, 0), _whisk)
	show_mesh(PenthouseLarder.cached("whisk", _whisk_mesh), Vector3.ZERO, _spin)
	_cream = show_mesh(PenthouseLarder.cached("cream", func() -> Mesh:
		return PenthouseLarder.turned([Vector2(0.082, 0.0), Vector2(0.07, 0.004), Vector2(0.05, 0.016), Vector2(0.03, 0.012), Vector2(0, 0.02)], "#ffffff", 28)), Vector3(0, 0.1, 0.1))
	_paint = StandardMaterial3D.new()
	_paint.roughness = 0.35
	_cream.material_override = _paint
	_knob = pivot(Vector3(0.062, 0.3, -0.03))
	show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.02, 0.014, "pent_brass"), PenthouseLarder.tilted(Vector3(0, 0, PI / 2.0), Vector3(0.007, 0, 0))],
		[PenthouseLarder.slab(Vector3(0.012, 0.046, 0.01), 0.004, "#22160e r0.35"), Vector3(0.018, 0.01, 0)]]), Vector3.ZERO, _knob)
	_switch = handle("Switch it on", Vector3(0.18, 0.15, 0.36), Vector3(0, 0.32, 0.0), func(_player: Player) -> void:
		speed = (speed + 1) % SPEEDS.size()
		sound("click", _knob.position, -10.0)
		_show())
	handle("Taste the cream", Vector3(0.22, 0.13, 0.2), Vector3(0, 0.1, 0.13), func(_player: Player) -> void:
		if speed > 0:
			Captions.say(self, "Not with the whisk going.")
			return
		sound("slurp", _cream.position, -14.0, 1.3)
		Captions.say(self, "Sweet, thin and cold." if whipped < 0.6 else ("Soft peaks and vanilla. Leave it there." if whipped < 1.5 else "That is butter now.")))
	_hum = loop("loop_penthouse_kitchen_mixer", Vector3(0, 0.3, 0), -14.0, 12.0)
	_show()
	mind_visits()


static func _whisk_mesh() -> Mesh:
	var parts: Array = [[PenthouseLarder.disc(0.007, 0.07, PenthouseLarder.SILVER), Vector3(0, 0.035, 0)]]
	for i: int in 5:
		var path: Array[Vector3] = [Vector3(0.006, 0, 0), Vector3(0.026, -0.035, 0), Vector3(0.034, -0.07, 0), Vector3(0.024, -0.1, 0), Vector3(0, -0.112, 0), Vector3(-0.024, -0.1, 0), Vector3(-0.034, -0.07, 0), Vector3(-0.026, -0.035, 0), Vector3(-0.006, 0, 0)]
		parts.append([PenthouseLarder.bent(path, 0.0013, PenthouseLarder.SILVER, 5), Transform3D(Basis(Vector3.UP, PI * i / 5.0), Vector3.ZERO)])
	return PenthouseLarder.gather(parts)


func capture() -> Variant:
	return whipped


func restore(state: Variant) -> void:
	whipped = float(state)
	_show()


func _show() -> void:
	_switch.prompt = ["Switch it on", "Faster", "Fastest", "Switch it off"][speed]
	_knob.rotation.x = speed * 0.45
	set_process(speed > 0)
	if speed == 0:
		_hum.stop()
	else:
		_hum.pitch_scale = 0.6 + speed * 0.22
		if not _hum.playing:
			_hum.play()
	_paint.albedo_color = Color("f6f0e2").lerp(Color("f0d470"), clampf(whipped - 1.0, 0.0, 1.0))
	_cream.scale = Vector3(1, 0.3 + minf(whipped, 1.2) * 1.5 - maxf(whipped - 1.2, 0.0), 1)


func _process(delta: float) -> void:
	_whisk.rotation.y += SPEEDS[speed] * 0.35 * delta
	_spin.rotation.y -= SPEEDS[speed] * 2.0 * delta
	var before := whipped
	whipped = minf(whipped + delta * SPEEDS[speed] / 200.0, 2.0)
	_cream.scale.y = 0.3 + minf(whipped, 1.2) * 1.5 - maxf(whipped - 1.2, 0.0)
	_paint.albedo_color = Color("f6f0e2").lerp(Color("f0d470"), clampf(whipped - 1.0, 0.0, 1.0))
	if before < 0.8 and whipped >= 0.8 and away() < CLOSE:
		Captions.say(self, "The cream holds a peak. Stop there.")
	elif before < 1.6 and whipped >= 1.6 and away() < CLOSE:
		Captions.say(self, "You have made butter.")


func _left_alone() -> void:
	speed = 0
	if whipped > 1.5:
		whipped = 0.0
	_show()
