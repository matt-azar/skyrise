class_name CathedralGlassLens
extends Prop
## A panel of old fragments on a lit table, with a magnifier to slide over it. Some of
## the people who painted the pieces left something small on them.

const PANEL := Vector2(0.9, 0.62)
const MIDDLE := Vector3(0, 1.08, 0.0)
const LEAN := -32.0 ## Degrees that the table's top leans back from upright.
const LENS := 0.082
const POWER := 3.4
const NEAR := 0.03 ## How close, in meters, the lens must be to find something.
## Where things are, in meters from the panel's lower left. The order is that of `found`.
const FINDS: Array[Array] = [
	["mouse", Vector2(0.375, 0.238), "A mouse, eating the lead. Nobody ordered a mouse."],
	["cold", Vector2(0.517, 0.381), "\"So cold the paint froze.\" It is very small, and it has been up a wall for 500 years."],
	["thumb", Vector2(0.679, 0.077), "A thumbprint in the brown paint, fired in for good."],
	["twelve", Vector2(0.231, 0.542), "Twelve boats, each no bigger than a grain of barley."],
	["lamp", Vector2(0.082, 0.394), "One word of a sentence. The rest of the window is gone."],
]

var found: Array[String] = []

var _station: PropStation
var _lens: Node3D
var _glass: ShaderMaterial
var _at := Vector2(0.45, 0.31)
var _lean: Basis
var _near := -1


func _ready() -> void:
	remember()
	_lean = Basis(Vector3.RIGHT, deg_to_rad(LEAN))
	var picture := CathedralGlassThings.SHOP + "fragments.jpg"
	var panel := part(CathedralGlassThings.quad(PANEL, CathedralGlassThings.shining(picture, 1.0)), MIDDLE)
	panel.basis = _lean
	panel.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_glass = ShaderMaterial.new()
	_glass.shader = load("res://game/props/cathedral/glass_lens.gdshader")
	_glass.set_shader_parameter(&"painting", load(picture))
	_glass.set_shader_parameter(&"reach", Vector2(LENS / POWER / PANEL.x, LENS / POWER / PANEL.y))
	_lens = pivot(MIDDLE)
	_lens.basis = _lean
	part(CathedralGlassThings.quad(Vector2.ONE * LENS * 2.0, _glass), Vector3(0, 0, 0.004), _lens)
	var rim: Array[Vector3] = []
	for i: int in 29:
		rim.append(Vector3(cos(TAU * i / 28.0), sin(TAU * i / 28.0), 0) * LENS + Vector3(0, 0, 0.004))
	tube(rim, 0.006, "#a8843f r0.32 m0.9", _lens)
	tube([Vector3(LENS, -0.01, 0.004), Vector3(LENS + 0.03, -0.02, 0.006), Vector3(LENS + 0.12, -0.06, 0.008)], 0.009, "#33231a r0.5", _lens)
	_station = station("Look closer", "[Mouse]  Move the lens", Vector3(PANEL.x, 0.5, 0.5), MIDDLE, MIDDLE + _lean * Vector3(0, -0.03, 0.62), MIDDLE)
	_station.field_of_view = 62.0
	_station.pressed.connect(_on_pressed)
	_station.began.connect(func() -> void: set_process(true))
	_station.finished.connect(func() -> void: set_process(false))
	set_process(false)
	move(Vector2.ZERO)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var by := (event as InputEventMouseMotion).screen_relative * 0.0008 * Settings.mouse_sensitivity
		move(Vector2(by.x, -by.y))


func _process(delta: float) -> void:
	var stick := _station.stick()
	if stick != Vector2.ZERO:
		move(Vector2(stick.x, -stick.y) * delta * 0.16)


## Slides the lens this many meters across and up.
func move(by: Vector2) -> void:
	_at = (_at + by).clamp(Vector2(0.03, 0.03), PANEL - Vector2(0.03, 0.03))
	_lens.position = MIDDLE + _lean * Vector3(_at.x - PANEL.x / 2.0, _at.y - PANEL.y / 2.0, 0.012)
	_glass.set_shader_parameter(&"at", Vector2(_at.x / PANEL.x, 1.0 - _at.y / PANEL.y))
	if not _station.in_use():
		return
	var close := -1
	for i: int in FINDS.size():
		if _at.distance_to(FINDS[i][1]) < NEAR:
			close = i
	if close >= 0 and close != _near:
		var id := String(FINDS[close][0])
		if id not in found:
			found.append(id)
			sound("cathedral_glass_done", MIDDLE, -10.0, 1.3)
		Captions.say(self, String(FINDS[close][2]), 4.0)
	_near = close


func capture() -> Dictionary:
	return {"found": found}


func restore(state: Dictionary) -> void:
	found.assign(state.get("found", []) as Array)
