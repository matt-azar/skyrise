extends Prop
## A barograph: a clockwork drum that has drawn a week of air pressure.

const WIDTH := 560
const TALL := 120

var _arm: Node3D
var _drum: MeshInstance3D
var _shaking: Tween


func _ready() -> void:
	var paper := Image.create(WIDTH, TALL, false, Image.FORMAT_RGB8)
	paper.fill(Color("e9dfc4"))
	for x: int in WIDTH:
		for y: int in TALL:
			if y % 20 == 0 or x % 20 == 0:
				paper.set_pixel(x, y, Color("c79a86") if x % 80 == 0 or y % 60 == 0 else Color("dcc3ae"))
	var last := pressure(0.0)
	for x: int in WIDTH - 24: # The rest of the week has not happened yet.
		var here := pressure(float(x) / WIDTH)
		for y: int in range(mini(last, here), maxi(last, here) + 2):
			paper.set_pixel(x, clampi(y, 0, TALL - 1), Color("3a2a78"))
		last = here
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.075
	mesh.bottom_radius = 0.075
	mesh.height = 0.15
	mesh.cap_top = false
	mesh.cap_bottom = false
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = ImageTexture.create_from_image(paper)
	paint.uv1_scale = Vector3(1, 2, 1) # The side takes the upper half of a cylinder's picture.
	paint.roughness = 0.9
	mesh.material = paint
	_drum = part(mesh, Vector3(0.11, 1.0, 0))
	cylinder(0.078, 0.008, Vector3(0.11, 1.08, 0), "museum_brass")
	cylinder(0.078, 0.008, Vector3(0.11, 0.92, 0), "museum_brass")
	_arm = pivot(Vector3(-0.17, 0.965, 0.06))
	tube([Vector3.ZERO, Vector3(0.24, 0.02, 0.02), Vector3(0.262, 0.022, 0.018)], 0.0022, "steel", _arm)
	ball(0.006, Vector3(0.262, 0.022, 0.018), "#3a2a78", _arm)
	for i: int in 5:
		cylinder(0.034, 0.008, Vector3(-0.13, 0.9 + i * 0.012, 0), "museum_brass")
	handle("Tap the glass", Vector3(0.5, 0.3, 0.3), Vector3(0, 1.02, 0), _tap)


## How far down the paper the pen was, at a share of the week.
func pressure(share: float) -> int:
	var line := 0.5 + 0.2 * sin(share * 7.0) + 0.1 * sin(share * 19.0 + 1.0) + 0.02 * sin(share * 88.0)
	if share > 0.55:
		line = lerpf(line, 0.5, smoothstep(0.55, 0.6, share)) # Two days ago it went perfectly level.
	return int(line * TALL)


func _tap(_player: Player) -> void:
	sound("museum_tap", Vector3(0, 1.0, 0.1), -6.0)
	if _shaking != null:
		_shaking.kill()
	_shaking = create_tween()
	for swing: float in [0.05, -0.035, 0.02, -0.01, 0.0]:
		_shaking.tween_property(_arm, "rotation:z", swing, 0.09)
	Captions.say(self, "29.92 inches. The needle is steady.")
