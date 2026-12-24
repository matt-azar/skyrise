extends Prop
## A chart recorder: a paper disc that turns once a day under a pen. The pen
## follows the steam. Every chart has the same mark at ten past three.

const DOTS := 512

var marks: Array[float] = [] # One for each five minutes of the day.

var _paper: Image
var _picture: ImageTexture
var _disc: Node3D
var _pen: Node3D
var _works: PlantWorks


func _ready() -> void:
	remember()
	_works = PlantWorks.of(self)
	var made := BowlingAssembly.new()
	made.rounded(Vector3(0.86, 1.02, 0.12), 0.03, Vector3(0, 1.45, 0.06), PlantKit.GREEN)
	made.lathe([Vector2(0.33, 0), Vector2(0.39, 0), Vector2(0.39, 0.05), Vector2(0.35, 0.06), Vector2(0.33, 0.05)], Vector3(0, 1.5, 0.12), PlantKit.BRASS, Vector3(90, 0, 0), 48)
	made.box(Vector3(0.5, 0.08, 0.01), Vector3(0, 1.01, 0.124), PlantKit.BRASS)
	made.text("STEAM  24 HOURS", 0.045, Vector3(0, 1.01, 0.131), "#1a1814 r0.6", "deco")
	part(made.build(), Vector3.ZERO)
	_disc = pivot(Vector3(0, 1.5, 0.135))
	_paper = Image.create_empty(DOTS, DOTS, false, Image.FORMAT_RGBA8)
	_picture = ImageTexture.create_from_image(_paper)
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * 0.68
	var look := StandardMaterial3D.new()
	look.albedo_texture = _picture
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	look.roughness = 0.9
	quad.material = look
	part(quad, Vector3.ZERO, _disc)
	cylinder(0.02, 0.03, Vector3(0, 1.5, 0.15), PlantKit.BRASS).rotation.x = PI / 2.0
	_pen = pivot(Vector3(0.36, 1.86, 0.15))
	var arm := BowlingAssembly.new()
	arm.box(Vector3(0.01, 0.36, 0.006), Vector3(0, -0.18, 0), PlantKit.STEEL)
	arm.cylinder(0.02, 0.02, Vector3.ZERO, PlantKit.BRASS, Vector3(90, 0, 0), 12)
	arm.box(Vector3(0.02, 0.03, 0.014), Vector3(0, -0.36, 0), "#8a2015 r0.4")
	part(arm.build(), Vector3.ZERO, _pen)
	_fill()
	_draw()
	handle("Change the chart", Vector3(0.8, 0.95, 0.12), Vector3(0, 1.47, 0.15), _on_used)
	var timer := Timer.new()
	timer.wait_time = 5.0
	timer.autostart = true
	timer.timeout.connect(_mark)
	add_child(timer)
	_mark()


func capture() -> Variant:
	return marks.duplicate()


func restore(state: Variant) -> void:
	marks.assign(state)
	_draw()


static func _now() -> int:
	var clock := Time.get_time_dict_from_system()
	return (int(clock.hour) * 60 + int(clock.minute)) / 5


## A day's worth, as if the machine had been drawing all along.
func _fill() -> void:
	marks.clear()
	for i: int in 288:
		marks.append(0.66 + 0.06 * sin(i * 0.09) + 0.025 * sin(i * 0.71) + 0.012 * sin(i * 2.3))
	marks[38] = 0.97
	marks[39] = 0.31


func _mark() -> void:
	if not PlantKit.is_near(self, 14.0):
		return
	var now := _now()
	if now != 38 and now != 39:
		marks[now] = _works.pressure
	_draw()
	_disc.rotation.z = TAU * now / 288.0 - 0.85
	_pen.rotation.z = lerpf(-0.95, -0.42, _works.pressure)


func _on_used(_player: Player) -> void:
	sound("page", Vector3(0, 1.5, 0.1), -6.0)
	var before := marks.duplicate()
	for i: int in 288:
		marks[i] = -1.0
	marks[38] = before[38]
	marks[39] = before[39]
	_draw()
	_mark()
	Captions.say(self, "A clean sheet. The mark at ten past three is printed on it.")


func _draw() -> void:
	_paper.fill(Color(0, 0, 0, 0))
	var middle := DOTS / 2.0
	for y: int in DOTS:
		var half := sqrt(maxf(middle * middle - (y - middle) * (y - middle), 0.0))
		_paper.fill_rect(Rect2i(int(middle - half), y, int(half * 2.0), 1), Color("ece2c4"))
	for ring: int in range(1, 9):
		for i: int in 720:
			_dot(TAU * i / 720.0, ring / 9.0, Color("b9795c"), 1)
	for hour: int in 24:
		for step: int in 90:
			_dot(TAU * hour / 24.0, 0.15 + 0.85 * step / 90.0, Color("b9795c"), 1)
	for i: int in 288:
		if marks[i] < 0.0:
			continue
		var next := marks[(i + 1) % 288] if marks[(i + 1) % 288] >= 0.0 else marks[i]
		for step: int in 12:
			_dot(TAU * (i + step / 12.0) / 288.0, 0.15 + 0.8 * lerpf(marks[i], next, step / 12.0), Color("28324f"), 3)
	_picture.update(_paper)


func _dot(turn: float, out: float, ink: Color, wide: int) -> void:
	var at := Vector2(sin(turn), -cos(turn)) * out * (DOTS / 2.0 - 4.0) + Vector2.ONE * DOTS / 2.0
	_paper.fill_rect(Rect2i(int(at.x), int(at.y), wide, wide), ink)
