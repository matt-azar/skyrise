class_name CasinoPoolTelescope
extends Prop
## A brass telescope on the deck. The sky it shows is better than the painted one. Whatever is
## held in the middle for a moment is named, and stays in the log.

const REACH := Vector2(30, 21) # How far it turns from the comet, in degrees
const SPEED := 9.0
const THINGS: Dictionary[String, Array] = {
	"comet": [Vector2(0, 0), 1.6, "The comet. It isn't due, and it's a little larger than yesterday."],
	"rings": [Vector2(24, 9), 1.6, "Saturn, tipped just so. The rings look cut out with scissors."],
	"moons": [Vector2(-21, 12), 1.7, "Jupiter and four moons. Marlowe took bets on which would hide first."],
	"moon": [Vector2(13, -11), 2.6, "The Moon. April 1962: nobody has been there yet."],
	"pair": [Vector2(-12, -10), 1.2, "Two stars going round each other, one gold and one blue. They never touch."],
	"window": [Vector2(2, 17), 1.2, "That isn't a star. It's a tall building, a very long way up, with one window lit."],
}

var found: Array[String] = []
var aim := Vector2(-6, -3)

var _station: PropStation
var _tube: Node3D
var _screen: MeshInstance3D
var _look: ShaderMaterial
var _speed := Vector2.ZERO
var _held_for := 0.0
var _over := ""


func _ready() -> void:
	_tube = pivot(Vector3(0, 1.2, 0))
	_tube.rotation.x = 0.42
	for piece: Array in [[0.055, 0.85, 0.5, "#ecdcb6 r0.35"], [0.062, 0.06, 0.05, "pent_brass"], [0.066, 0.07, 0.87, "pent_brass"], [0.032, 0.28, -0.06, "pent_brass"], [0.022, 0.12, -0.2, "#17130f r0.4"]]:
		cylinder(piece[0], piece[1], Vector3(0, 0, -(float(piece[2]) - 0.3)), piece[3], _tube).rotation.x = PI / 2.0
	cylinder(0.056, 0.004, Vector3(0, 0, -0.607), "#20405a r0.05 g0.2", _tube).rotation.x = PI / 2.0
	cylinder(0.014, 0.24, Vector3(0.07, 0.03, -0.1), "pent_brass", _tube).rotation.x = PI / 2.0
	rounded(Vector3(0.05, 0.12, 0.09), 0.01, Vector3(0, -0.07, 0), "pent_brass", _tube)
	_station = station("Look through the telescope", "[W] [A] [S] [D]  Turn it     [Esc]  Stop", Vector3(0.5, 0.6, 1.3), Vector3(0, 1.25, 0), Vector3(0, 1.32, 0.62), Vector3(0, 1.32, -0.4))
	_station.field_of_view = 50.0
	_screen = MeshInstance3D.new()
	var back := QuadMesh.new()
	back.size = Vector2(1.6, 1.2)
	back.material = Blocks.material("#000000 r1")
	var eyepiece := QuadMesh.new()
	eyepiece.size = Vector2(0.27, 0.27)
	_look = ShaderMaterial.new()
	_look.shader = load("res://game/props/casino/pool_scope.gdshader") as Shader
	_look.set_shader_parameter(&"sky_picture", load("res://art/textures/casino_pool/sky.png"))
	eyepiece.material = _look
	_screen.mesh = eyepiece
	_station.view.add_child(_screen)
	_screen.position = Vector3(0, 0, -0.18)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color.BLACK
	back.material = dark
	var cover := MeshInstance3D.new()
	cover.mesh = back
	cover.position = Vector3(0, 0, -0.01)
	_screen.add_child(cover)
	_screen.hide()
	_station.began.connect(func() -> void:
		get_tree().create_timer(0.35, false).timeout.connect(func() -> void: _screen.visible = _station.in_use())
		sound("casino_pool_mug", Vector3(0, 1.2, 0), -18.0, 1.5)
		set_process(true))
	_station.finished.connect(func() -> void:
		_screen.hide()
		set_process(false))
	_show()
	remember()
	set_process(false)


func _process(delta: float) -> void:
	_speed = _speed.lerp(_station.stick() * Vector2(1, -1) * SPEED, 1.0 - exp(-8.0 * delta))
	if _speed.length() > 0.01:
		aim = (aim + _speed * delta).clamp(-REACH, REACH)
		_show()
	var now := ""
	for id: String in THINGS:
		if aim.distance_to(THINGS[id][0]) < float(THINGS[id][1]):
			now = id
	_held_for = _held_for + delta if now == _over else 0.0
	_over = now
	if not now.is_empty() and _held_for > 0.7 and _held_for - delta <= 0.7:
		_find(now)


func _show() -> void:
	_look.set_shader_parameter(&"aim", aim)
	_look.set_shader_parameter(&"blur", clampf(_speed.length() / SPEED, 0.0, 1.0) * 0.12)
	_tube.rotation.y = -deg_to_rad(aim.x) * 0.5


func _find(id: String) -> void:
	var fresh := not found.has(id)
	if fresh:
		found.append(id)
		sound("casino_star", Vector3(0, 1.2, 0), -16.0, 1.2)
	var line := String(THINGS[id][2])
	if fresh:
		line += "  (%d of %d)" % [found.size(), THINGS.size()]
	Captions.say(self, line, 6.0)


func capture() -> Dictionary:
	return {"found": found, "x": aim.x, "y": aim.y}


func restore(state: Dictionary) -> void:
	found.assign(state.get("found", []))
	aim = Vector2(float(state.get("x", aim.x)), float(state.get("y", aim.y)))
	_show()
