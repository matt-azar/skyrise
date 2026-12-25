extends Prop
## The solar array: two wings of panels that tilt toward the sun together. The
## east console turns them, and so does the wheel on the near post.

const WING := Vector2(5.2, 2.2) # Along x, and across.
const HIGH := 1.75

var net: MoonControl

var _wings: Array[Node3D] = []
var _wheel: Node3D
var _dial: MoonControlMeter
var _motor: AudioStreamPlayer3D


func _ready() -> void:
	const METAL := "#b4b9bb r0.38 m0.75"
	var glass := StandardMaterial3D.new()
	glass.albedo_texture = _cells()
	glass.uv1_scale = Vector3(3, 2, 1) # A box shows its texture in thirds and halves.
	glass.metallic = 0.55
	glass.roughness = 0.28
	glass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	for side: float in [-1.0, 1.0]:
		var wing := pivot(Vector3(side * 3.1, HIGH, 0))
		var back := box(Vector3(WING.x, 0.05, WING.y), Vector3.ZERO, "#c9cdd0 r0.3 m0.8", wing)
		back.position.y = -0.03
		var face := PlaneMesh.new()
		face.size = WING - Vector2.ONE * 0.08
		var look := glass
		look.uv1_scale = Vector3(1, 1, 1)
		face.material = look
		part(face, Vector3(0, 0.0, 0), wing)
		for z: float in [-0.75, 0.75]:
			cylinder(0.03, WING.x, Vector3(0, -0.085, z), METAL, wing).rotation.z = PI / 2.0
		cylinder(0.07, WING.x + 0.2, Vector3(0, -0.12, 0), "#8fa392 r0.5", wing).rotation.z = PI / 2.0
		_wings.append(wing)
	rounded(Vector3(0.36, 0.46, 0.26), 0.03, Vector3(0, 1.05, 0.2), "#e4e6e0 r0.55")
	_dial = MoonControlMeter.add(self, self, "KW", Vector3(0, 1.17, 0.332), 0.07)
	_wheel = pivot(Vector3(0, 0.92, 0.36))
	var rim: Array[Vector3] = []
	for i: int in 17:
		rim.append(Vector3(cos(TAU * i / 16.0), sin(TAU * i / 16.0), 0) * 0.13)
	tube(rim, 0.013, "#d2571e r0.5", _wheel)
	for i: int in 3:
		var spoke := pivot(Vector3.ZERO, _wheel)
		spoke.rotation.z = TAU * i / 3.0
		box(Vector3(0.014, 0.13, 0.01), Vector3(0, 0.065, 0), METAL, spoke)
	handle("Tilt the panels", Vector3(0.44, 0.56, 0.4), Vector3(0, 1.0, 0.42), func(_who: Player) -> void:
		if net != null:
			net.tilt(fposmod(net.array_goal + 12.0, 96.0))
			create_tween().tween_property(_wheel, "rotation:z", _wheel.rotation.z - TAU * 0.5, 0.8).set_trans(Tween.TRANS_SINE)).name = "Wheel"
	_motor = loop("loop_moon_control_servo", Vector3(0, HIGH, 0), 0.0, 22.0)
	_motor.pitch_scale = 1.3
	MoonBase.outdoors(self)
	FloorManager.when_complete(func() -> void:
		net = MoonControl.of(self)
		if net != null:
			net.changed.connect(_on_changed)
			_on_changed(&"array"))


func _on_changed(what: StringName) -> void:
	if what != &"array":
		return
	for wing: Node3D in _wings:
		wing.rotation.x = deg_to_rad(net.array)
	_dial.point(net.power() / 13.5)
	var moving := net.array != net.array_goal
	if moving != _motor.playing:
		_motor.playing = moving


## Blue-black cells with silver lines between them.
func _cells() -> ImageTexture:
	var size := Vector2i(520, 220)
	var image := Image.create(size.x, size.y, true, Image.FORMAT_RGB8)
	var dice := RandomNumberGenerator.new()
	dice.seed = 11
	image.fill(Color("c9cdd0"))
	for x: int in 26:
		for y: int in 11:
			image.fill_rect(Rect2i(x * 20 + 1, y * 20 + 1, 18, 18), Color("23262f").lerp(Color("15161d"), dice.randf()))
			for k: int in 3:
				image.fill_rect(Rect2i(x * 20 + 5 + k * 5, y * 20 + 1, 1, 18), Color("5b5f68"))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)
