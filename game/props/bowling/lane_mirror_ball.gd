class_name BowlingMirrorBall
extends Prop
## Hangs over the lanes. In cosmic bowling, or on its own switch, it turns, and
## a light with a picture of dots in front of it does the work of a hundred
## reflections.

const TURN := 0.22

@export var ceiling := 7.4
@export var drop := 1.5

var on := false

var _cosmic := false
var _alone := false

var _ball: Node3D
var _lights: Array[OmniLight3D] = []

static var _dots: ImageTexture


func _ready() -> void:
	add_to_group(BowlingLane.COSMIC)
	add_to_group(&"bowling_mirror_ball")
	remember()
	var middle := Vector3(0, ceiling - drop, 0)
	cylinder(0.008, drop - 0.3, middle + Vector3(0, 0.3 + (drop - 0.3) / 2.0, 0), "chrome")
	cylinder(0.06, 0.05, Vector3(0, ceiling - 0.025, 0), "#23211f r0.5")
	cylinder(0.05, 0.06, middle + Vector3(0, 0.31, 0), "#23211f r0.5")
	_ball = pivot(middle)
	part(_mirrors(0.3), Vector3.ZERO, _ball)
	await FloorManager.breathe(self)
	for tint: Color in [Color("4fe0d8"), Color("ff7a3c")]:
		var light := OmniLight3D.new()
		light.light_color = tint
		light.light_energy = 8.0
		light.omni_range = 16.0
		light.omni_attenuation = 0.6
		light.light_specular = 0.3
		light.light_bake_mode = Light3D.BAKE_DISABLED
		light.light_projector = _dot_picture()
		# Pictures only show in lights with shadows, so ask for shadows of nothing.
		light.shadow_enabled = true
		light.shadow_caster_mask = 0
		light.hide()
		light.position = middle
		light.rotation.y = 0.27 * _lights.size()
		add_child(light)
		_lights.append(light)
	set_process(false)


func capture() -> Variant:
	return [_cosmic, _alone]


func restore(state: Variant) -> void:
	_cosmic = state[0]
	_alone = state[1]
	_turn_on(_cosmic or _alone)


func set_cosmic(now: bool) -> void:
	_cosmic = now
	_turn_on(_cosmic or _alone)


func set_mirror_ball(now: bool) -> void:
	_alone = now
	_turn_on(_cosmic or _alone)


func _turn_on(now: bool) -> void:
	on = now
	for light: OmniLight3D in _lights:
		light.visible = on
	set_process(on)


func _process(delta: float) -> void:
	_ball.rotate_y(delta * TURN)
	for i: int in _lights.size():
		_lights[i].rotate_y(delta * TURN * (1.0 if i == 0 else -0.7))


## A ball of small flat mirrors, each facing its own way.
static func _mirrors(radius: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var paint := StandardMaterial3D.new()
	paint.metallic = 0.75
	paint.roughness = 0.08
	paint.albedo_color = Color(0.86, 0.88, 0.9)
	tool.set_material(paint)
	var rows := 18
	for row: int in rows:
		var low := PI * row / rows - PI / 2.0
		var high := PI * (row + 1) / rows - PI / 2.0
		var many := maxi(int(cos((low + high) / 2.0) * 36.0), 5)
		for i: int in many:
			var a := TAU * i / many
			var b := TAU * (i + 0.93) / many
			var points: Array[Vector3] = []
			for corner: Vector2 in [Vector2(a, low), Vector2(b, low), Vector2(b, high - 0.012), Vector2(a, high - 0.012)]:
				points.append(Vector3(cos(corner.y) * sin(corner.x), sin(corner.y), cos(corner.y) * cos(corner.x)) * radius)
			var normal := (points[0] + points[1] + points[2] + points[3]).normalized()
			for corner: int in [0, 2, 1, 0, 3, 2]:
				tool.set_normal(normal)
				tool.add_vertex(points[corner])
	return tool.commit()


## White dots on black, spread evenly enough round the ball.
static func _dot_picture() -> ImageTexture:
	if _dots == null:
		var image := Image.create(1024, 512, false, Image.FORMAT_RGB8)
		image.fill(Color(0.02, 0.02, 0.02))
		for row: int in 16:
			var up := PI * (row + 0.5) / 16.0
			var many := maxi(int(sin(up) * 34.0), 3)
			for i: int in many:
				var middle := Vector2((i + 0.5 * (row % 2) + 0.5) / many * 1024.0, up / PI * 512.0)
				var size := Vector2(7.0 / maxf(sin(up), 0.2), 7.0)
				for y: int in range(-8, 9):
					for x: int in range(int(-size.x) - 1, int(size.x) + 2):
						var far := Vector2(x / size.x, y / size.y).length()
						if far < 1.0 and absi(int(middle.y) + y - 256) < 255:
							image.set_pixel(posmod(int(middle.x) + x, 1024), int(middle.y) + y, Color.WHITE * smoothstep(1.0, 0.6, far))
		_dots = ImageTexture.create_from_image(image)
	return _dots
