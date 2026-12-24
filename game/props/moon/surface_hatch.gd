class_name MoonSurfaceHatch
extends Prop
## A hatch in the dust, marked 68. It is warm, and something is behind it. The floor
## below this one is a haunted house. It never opens.

const IRON := "#33302e r0.55 m0.3"
const BRASS := "#a8843c r0.35 m0.5"
const LISTEN := 14.0
const HEARD: Array[String] = ["loop_haunted_attic_clock", "loop_haunted_attic_organ"]

var times := 0

var _wheel: Node3D
var _knocker: Node3D
var _lid: Node3D
var _below: AudioStreamPlayer
var _hush: Tween


func _ready() -> void:
	var shape := MoonSurfaceShape.new()
	shape.lathe([Vector2(0.62, -0.2), Vector2(0.82, -0.2), Vector2(0.82, 0.1), Vector2(0.76, 0.15), Vector2(0.66, 0.15), Vector2(0.62, 0.1)], Vector3.ZERO, IRON, Vector3.ZERO, 40)
	for i: int in 16:
		var a := TAU * i / 16.0
		shape.ball(Vector3(0.055, 0.04, 0.055), Vector3(sin(a) * 0.71, 0.15, cos(a) * 0.71), BRASS, Vector3.ZERO, 8)
	for x: float in [-0.2, 0.2]:
		shape.rounded(Vector3(0.1, 0.09, 0.3), 0.02, Vector3(x, 0.17, -0.68), IRON)
	MoonSurfaceKit.show_mesh(self, shape.finish(MoonSurfaceKit.paint()))
	_lid = pivot(Vector3.ZERO)
	var lid := MoonSurfaceShape.new()
	lid.lathe([Vector2(0, -0.1), Vector2(0.62, -0.1), Vector2(0.62, 0.1), Vector2(0.58, 0.14), Vector2(0.42, 0.18), Vector2(0.2, 0.2), Vector2(0, 0.205)], Vector3.ZERO, IRON, Vector3.ZERO, 40)
	for i: int in 24: # A border of leaves, which no one at the station would have ordered
		var a := TAU * i / 24.0
		lid.ball(Vector3(0.035, 0.02, 0.085), Vector3(sin(a) * 0.53, 0.152, cos(a) * 0.53), BRASS, Vector3(0, rad_to_deg(a) + (38 if i % 2 == 0 else -38), 0), 8)
	MoonSurfaceKit.show_mesh(self, lid.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _lid)
	var number := MoonSurfaceKit.lettering(self, "68", 0.24, Vector3(0, 0.193, 0.3), Color("c8a050"), "serif_bold", _lid)
	number.rotation.x = -PI / 2.0 + 0.11
	_wheel = pivot(Vector3(0, 0.29, -0.06), _lid)
	var wheel := MoonSurfaceShape.new()
	var rim: Array[Vector3] = []
	for i: int in 25:
		rim.append(Vector3(sin(TAU * i / 24.0) * 0.19, 0, cos(TAU * i / 24.0) * 0.19))
	wheel.tube(rim, 0.017, BRASS)
	for i: int in 3:
		var a := TAU * i / 3.0
		wheel.tube([Vector3.ZERO, Vector3(sin(a) * 0.19, 0, cos(a) * 0.19)], 0.012, BRASS)
	wheel.cylinder(0.03, 0.14, Vector3(0, -0.04, 0), IRON)
	MoonSurfaceKit.show_mesh(self, wheel.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _wheel)
	# A door knocker, on a hatch, on the Moon.
	_knocker = pivot(Vector3(0.36, 0.2, 0.0), _lid)
	var ring := MoonSurfaceShape.new()
	var loop_path: Array[Vector3] = []
	for i: int in 13:
		loop_path.append(Vector3(sin(TAU * i / 12.0) * 0.06, 0.012, 0.06 + cos(TAU * i / 12.0) * 0.06))
	ring.tube(loop_path, 0.012, BRASS)
	ring.ball(Vector3(0.07, 0.05, 0.05), Vector3(0, 0.012, 0), BRASS, Vector3.ZERO, 10)
	MoonSurfaceKit.show_mesh(self, ring.finish(MoonSurfaceKit.paint()), Vector3.ZERO, _knocker)
	# Around it the dust has been driven off by the warmth.
	var shades := Gradient.new()
	shades.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	shades.colors = PackedColorArray([Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.75), Color(1, 1, 1, 0)])
	var fading := GradientTexture2D.new()
	fading.gradient = shades
	fading.fill = GradientTexture2D.FILL_RADIAL
	fading.fill_from = Vector2(0.5, 0.5)
	fading.fill_to = Vector2(1.0, 0.5)
	var dust := StandardMaterial3D.new()
	dust.albedo_color = Color("4a4642")
	dust.albedo_texture = fading
	dust.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dust.roughness = 1.0
	var sheet := PlaneMesh.new()
	sheet.size = Vector2(3.8, 3.8)
	sheet.material = dust
	var bare := MeshInstance3D.new()
	bare.mesh = sheet
	bare.position.y = 0.03
	bare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bare)
	Blocks.add_shape(self, "Hatch", Vector3(1.5, 0.3, 1.5), Vector3(0, 0.0, 0))
	handle("Turn the wheel", Vector3(0.42, 0.16, 0.42), Vector3(0, 0.3, -0.06), func(_who: Player) -> void: _try())
	handle("Knock", Vector3(0.2, 0.16, 0.24), Vector3(0.4, 0.25, 0.06), func(_who: Player) -> void: _knock())
	handle("Listen at the lid", Vector3(0.26, 0.14, 0.5), Vector3(-0.42, 0.22, 0.0), func(_who: Player) -> void: _listen())
	handle("Feel the iron", Vector3(0.5, 0.12, 0.24), Vector3(0, 0.22, 0.4), func(_who: Player) -> void:
		MoonBase.enter(self, "hatch_68")
		Captions.say(self, "It is warm. Through the glove, it is warm.", 3.5))
	_below = AudioStreamPlayer.new()
	_below.bus = Sounds.ROOM_BUS # Muffled, as everything is that comes up through the boots.
	add_child(_below)
	_footprints()
	remember()
	MoonBase.outdoors(self)


func _try() -> void:
	MoonBase.enter(self, "hatch_68")
	var tween := create_tween()
	tween.tween_property(_wheel, ^"rotation:y", _wheel.rotation.y + 0.16, 0.9).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_wheel, ^"rotation:y", _wheel.rotation.y, 0.25)
	sound("moon_surface_wheel", Vector3.UP * 0.2, 4.0)
	tween.tween_callback(func() -> void: Captions.say(self, "Somebody is holding it from the other side.", 3.5))


## Three knocks. After a while, four.
func _knock() -> void:
	MoonBase.enter(self, "hatch_68")
	var tween := create_tween()
	for i: int in 3:
		tween.tween_property(_knocker, ^"rotation:x", -0.7, 0.22)
		tween.tween_property(_knocker, ^"rotation:x", 0.0, 0.08)
		tween.tween_callback(sound.bind("moon_surface_clap", Vector3.UP * 0.2, 2.0, 0.35))
		tween.tween_interval(0.08)
	tween.tween_interval(2.6)
	tween.tween_callback(func() -> void:
		sound("moon_surface_answer", Vector3.UP * 0.2, 8.0)
		var base := MoonBase.of(self)
		if base != null:
			base.tell(&"thump", {"at": global_position, "size": 0.35}))
	for i: int in 4:
		tween.tween_property(_lid, ^"position:y", 0.008, 0.04)
		tween.tween_property(_lid, ^"position:y", 0.0, 0.08)
		tween.tween_interval(0.5)


func _listen() -> void:
	MoonBase.enter(self, "hatch_68")
	_below.stream = Sounds.stream(HEARD[times % 2])
	Captions.say(self, ["A clock. A large one, in a hall.", "An organ. Someone is practicing."][times % 2], 4.0)
	times += 1
	_below.volume_db = -30.0
	_below.play()
	if _hush != null:
		_hush.kill()
	_hush = create_tween()
	_hush.tween_property(_below, ^"volume_db", 2.0, 1.5)
	_hush.tween_interval(LISTEN)
	_hush.tween_property(_below, ^"volume_db", -40.0, 2.0)
	_hush.tween_callback(_below.stop)


## Small bare feet. They begin in the middle of untouched dust and stop at the lid.
func _footprints() -> void:
	var here := Vector2(global_position.x, global_position.z)
	var path := PackedVector2Array([here + Vector2(-13.5, -8.5), here + Vector2(-9.0, -7.4), here + Vector2(-5.5, -4.2), here + Vector2(-3.2, -2.9), here + Vector2(-0.75, -0.95)])
	MoonSurfacePrints.show_in(self, MoonSurfacePrints.walk(path, MoonSurfacePrints.BARE, 0.42, 0.25, 0.0, 5), 45.0)


func capture() -> Dictionary:
	return {"times": times}


func restore(state: Dictionary) -> void:
	times = int(state.get("times", 0))
