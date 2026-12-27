class_name CathedralTranseptBrass
extends Prop
## A brass in the floor, a copy of a real one. The player lays paper over it and rubs it with wax, and the figure
## comes up under the hand. A finished rubbing goes to the rail by the wall.

const SIZE := Vector2(0.66, 1.485)
const PIXELS := Vector2i(66, 148) ## Of the wax on the paper: one for each centimeter.
const BRUSH := 5.5
const WHOLE := 0.62 ## The share of the paper that has to be rubbed.
const RUBBED := 105 ## How thick the wax has to be there, of 255.
const PLATES := "res://art/pictures/cathedral_transept/brass_%s.png"
const COLORS: Array[Color] = [Color("201d20"), Color("7a5a20"), Color("1d3a86")]
const NAMES: Dictionary[String, String] = {
	"trumpington": "Sir Roger de Trumpington, 1289",
	"nelond": "Thomas Nelond, Prior of Lewes, 1433",
	"cobham": "Joan, Lady Cobham, about 1320",
	"wensley": "A priest at Wensley, about 1360",
	"wyvill": "Robert Wyvill, Bishop of Salisbury, 1375",
	"corp": "John Corp and his granddaughter Eleanor, 1391",
}

@export var which := "nelond"

var wax: PackedByteArray = []
var color := 0

var _station: PropStation
var _paper: MeshInstance3D
var _look: ShaderMaterial
var _texture: ImageTexture
var _ball: Node3D
var _at := Vector2.ZERO # From the middle, in meters.
var _done := 0 # Pixels that have enough wax.
var _dirty := false
var _rub: AudioStreamPlayer3D
var _loud := 0.0
var _told := false


func _ready() -> void:
	var metal := ShaderMaterial.new()
	metal.shader = load("res://game/props/cathedral/transept_brass.gdshader") as Shader
	metal.set_shader_parameter(&"plate", load(PLATES % which))
	part(CathedralTransept.sheet(SIZE, metal), Vector3(0, 0.004, 0)).rotation.x = -PI / 2.0
	_station = station("Lay paper on the brass", "", Vector3(SIZE.x, 0.08, SIZE.y), Vector3(0, 0.04, 0), Vector3(0, 1.42, 0.42), Vector3(0, 0, 0.04))
	_station.field_of_view = 66.0
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_station.pressed.connect(_on_pressed)
	set_process(false)


## What the sheet's material shows, for the paper here and for the rail.
static func paper_look(plate: String, image: Image, tint: Color) -> ShaderMaterial:
	var look := ShaderMaterial.new()
	look.shader = load("res://game/props/cathedral/transept_rubbing.gdshader") as Shader
	look.set_shader_parameter(&"plate", load(PLATES % plate))
	look.set_shader_parameter(&"wax", ImageTexture.create_from_image(image))
	look.set_shader_parameter(&"color", tint)
	return look


func coverage() -> float:
	return float(_done) / (PIXELS.x * PIXELS.y)


func _begin() -> void:
	if wax.is_empty():
		_start_over()
	_ball.show()
	_told = coverage() > WHOLE
	_show_hint()
	set_process(true)


func _end() -> void:
	set_process(false)
	_rub.stop()
	_ball.hide()


func _start_over() -> void:
	wax.resize(PIXELS.x * PIXELS.y)
	wax.fill(0)
	_done = 0
	_told = false
	var image := Image.create_from_data(PIXELS.x, PIXELS.y, false, Image.FORMAT_L8, wax)
	if _paper == null:
		_look = paper_look(which, image, COLORS[color])
		_texture = _look.get_shader_parameter(&"wax")
		_paper = part(CathedralTransept.sheet(SIZE + Vector2(0.06, 0.06), _look), Vector3(0, 0.007, 0))
		_paper.rotation.x = -PI / 2.0
		(_paper.mesh as QuadMesh).size = SIZE
		for i: int in 4: # Weights on its corners
			lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.024, 0.012), Vector2(0.012, 0.016), Vector2(0.008, 0.026), Vector2(0, 0.03)], Vector3((SIZE.x / 2.0 - 0.02) * (1 if i % 2 else -1), 0.008, (SIZE.y / 2.0 - 0.02) * (1 if i > 1 else -1)), CathedralTransept.BRASS, _paper.get_parent()).add_to_group(&"transept_weights")
		_ball = pivot(Vector3.ZERO)
		lathe([Vector2(0, 0), Vector2(0.024, 0), Vector2(0.03, 0.006), Vector2(0.03, 0.02), Vector2(0.024, 0.027), Vector2(0, 0.028)], Vector3(0, 0.009, 0), "#1a181a r0.35", _ball)
		_rub = loop("loop_cathedral_transept_rub", Vector3.ZERO, -8.0, 8.0, _ball)
	_texture.update(image)
	_paper.show()
	_weights(true)
	sound("cathedral_transept_paper", Vector3(0, 0.1, 0), -4.0)


func _weights(on: bool) -> void:
	for node: Node in get_children():
		if node.is_in_group(&"transept_weights"):
			(node as Node3D).visible = on


func _show_hint() -> void:
	_station.say_hint(("[Enter]  Hang it on the rail      " if coverage() > WHOLE else "Move the mouse, or [WASD]  Rub      ") + "[1] [2] [3]  Change the wax      [R]  Fresh paper      [Esc]  Step away")


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		rub((event as InputEventMouseMotion).screen_relative * 0.0011 * maxf(Settings.mouse_sensitivity, 0.3))
		return
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	var code := key.physical_keycode if key.physical_keycode != 0 else key.keycode
	if code >= KEY_1 and code <= KEY_3:
		color = code - KEY_1
		_look.set_shader_parameter(&"color", COLORS[color])
	elif code == KEY_R:
		_start_over()
		_show_hint()
	elif (code == KEY_ENTER or code == KEY_KP_ENTER) and coverage() > WHOLE:
		keep()


## Moves the wax across the paper, pressing as it goes.
func rub(by: Vector2) -> void:
	var steps := clampi(ceili(by.length() / 0.02), 1, 24)
	for i: int in steps:
		_at = (_at + by / steps).clamp(-SIZE / 2.0, SIZE / 2.0)
		_press(int(26.0 + 400.0 * by.length() / steps))
	_loud = minf(_loud + by.length() * 9.0, 1.0)
	_dirty = true
	_ball.position = Vector3(_at.x, 0, _at.y)


## Rubs the top of the paper, for pictures and to try the look.
func rub_top(share: float) -> void:
	_at = -SIZE / 2.0
	var side := 1.0
	while _at.y < SIZE.y * (share - 0.5):
		rub(Vector2(SIZE.x * side, 0))
		rub(Vector2(0, 0.045))
		side = -side


func _press(amount: int) -> void:
	var middle := (_at / SIZE + Vector2.ONE * 0.5) * Vector2(PIXELS)
	for y: int in range(maxi(floori(middle.y - BRUSH), 0), mini(ceili(middle.y + BRUSH), PIXELS.y)):
		for x: int in range(maxi(floori(middle.x - BRUSH), 0), mini(ceili(middle.x + BRUSH), PIXELS.x)):
			var away := middle.distance_to(Vector2(x + 0.5, y + 0.5)) / BRUSH
			if away < 1.0:
				var i := y * PIXELS.x + x
				var before := wax[i]
				var after := mini(before + int(amount * (1.0 - away * away)), 255)
				wax[i] = after
				if before < RUBBED and after >= RUBBED:
					_done += 1


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		rub(stick * delta * 0.55)
	if _dirty:
		_dirty = false
		_texture.update(Image.create_from_data(PIXELS.x, PIXELS.y, false, Image.FORMAT_L8, wax))
	_loud = move_toward(_loud, 0.0, delta * 4.0)
	if _loud > 0.05 and not _rub.playing:
		_rub.play()
	elif _loud <= 0.05 and _rub.playing:
		_rub.stop()
	_rub.volume_db = -20.0 + 12.0 * _loud
	if not _told and coverage() > WHOLE:
		_told = true
		_show_hint()
		Captions.say(self, "%s. The rubbing is finished." % NAMES[which], 5.0)


## Takes the sheet up and hangs it on the rail.
func keep() -> void:
	var rail := get_tree().get_first_node_in_group(CathedralTranseptRail.GROUP) as CathedralTranseptRail
	if rail != null:
		rail.hang(which, wax, color)
	sound("cathedral_transept_paper", Vector3(0, 0.3, 0), -4.0)
	wax = []
	_paper.hide()
	_weights(false)
	_station.leave()
	Captions.say(self, "The rubbing is on the rail by the west wall.", 4.0)
	Cathedral.keep(self, "brass")
	fact("cathedral_brass")
