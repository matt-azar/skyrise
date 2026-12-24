extends Prop
## The flame that is kept up in the skull, "so that the mystic head again sent
## forth its vapory spout". A stick of sandalwood makes him blow.

const FIRE := Vector3(-4.62, 1.60, 0.05)
const SECONDS := 6.0

var blowing := 0.0

var _flames: Array[MeshInstance3D] = []
var _jet: ShaderMaterial
var _light: OmniLight3D
var _crackle: AudioStreamPlayer3D
var _stick: MeshInstance3D


func _ready() -> void:
	lathe([Vector2(0, 0), Vector2(0.10, 0), Vector2(0.12, 0.02), Vector2(0.23, 0.10), Vector2(0.25, 0.15), Vector2(0.235, 0.15), Vector2(0.11, 0.05), Vector2(0, 0.045)], FIRE, "#3b2a1c r0.6")
	for i: int in 9:
		var a := i * 2.4
		ball(0.035 + 0.012 * (i % 3), FIRE + Vector3(cos(a) * 0.012 * i, 0.075, sin(a) * 0.012 * i), "#ff7a2a g1.6" if i % 2 else "#2a1c16 r0.95")
	for i: int in 4:
		var flame := lathe([Vector2(0, 0), Vector2(0.045, 0.05), Vector2(0.05, 0.09), Vector2(0.03, 0.17), Vector2(0.0, 0.30)], FIRE + Vector3(0.07 * cos(i * 1.7), 0.07, 0.07 * sin(i * 1.7)), "#ffb45e g3" if i % 2 else "#ff8a3a g2.4")
		flame.scale = Vector3.ONE * (0.75 + 0.12 * i)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	var smoke := MobyBower.vapor(self, Vector2(2.0, 3.6), FIRE + Vector3(0, 0.2, 0), {"strength": 0.34})
	_jet = smoke.material_override
	_light = lamp(FIRE + Vector3(-0.2, 0.5, 0.1), Color("ffa860"), 1.1, 3.6)
	_crackle = loop("loop_fire", FIRE, -24.0, 7.0)
	# The sticks lie on the snout, where a visitor can reach them.
	for i: int in 7:
		var stick := cylinder(0.008, 0.22, Vector3(-5.75 + 0.02 * i, 1.415 + 0.012 * (i % 2), 0.36 + 0.008 * i), "#8a5a34 r0.85")
		stick.rotation = Vector3(0.1 * (i % 3 - 1), 0.2 * (i % 3), PI / 2.0)
	_stick = cylinder(0.008, 0.22, Vector3.ZERO, "#8a5a34 r0.85")
	_stick.hide()
	handle("Lay sandalwood on the fire", Vector3(0.5, 0.35, 0.5), Vector3(-5.7, 1.46, 0.42), func(_player: Player) -> void: feed())
	MobyBower.every(self, 1.0, func() -> void:
		var near := MobyBower.away(self) < 12.0
		set_process(near)
		if near != _crackle.playing:
			_crackle.playing = near)


func feed() -> void:
	if blowing > 0.0:
		return
	blowing = SECONDS
	_stick.show()
	_stick.position = Vector3(-5.7, 1.5, 0.4)
	_stick.rotation = Vector3(0, 0, PI / 2.0)
	var toss := create_tween()
	toss.tween_property(_stick, "position", Vector3(-5.1, 2.1, 0.2), 0.3).set_ease(Tween.EASE_OUT)
	toss.tween_property(_stick, "position", FIRE + Vector3(0, 0.12, 0), 0.25).set_ease(Tween.EASE_IN)
	toss.tween_callback(func() -> void:
		_stick.hide()
		sound("moby_bower_spout", FIRE + Vector3(0, 0.6, 0), -4.0))
	fact("moby_bower_altar")


func _process(delta: float) -> void:
	var now := Time.get_ticks_msec() * 0.001
	blowing = maxf(blowing - delta, 0.0)
	var force := smoothstep(0.0, 0.8, SECONDS - 0.5 - blowing) * smoothstep(0.0, 3.0, blowing) if blowing > 0.0 else 0.0
	for i: int in _flames.size():
		var lick := 0.85 + 0.16 * sin(now * (7.0 + i * 1.3) + i * 2.0) + 0.09 * sin(now * 17.0 + i)
		_flames[i].scale = Vector3(0.85, lick * (1.0 + 0.9 * force), 0.85) * (0.75 + 0.12 * i)
		_flames[i].rotation.z = 0.08 * sin(now * 5.0 + i * 1.7)
	_light.light_energy = 1.1 + 0.10 * sin(now * 9.0) + 0.07 * sin(now * 15.3) + force * 1.4
	_jet.set_shader_parameter(&"burst", force * 1.1)
