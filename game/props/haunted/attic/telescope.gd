class_name HauntedSpyglass
extends HauntedAtticProp
## A brass telescope at the belfry window. Out over the city hangs a black
## balloon. Someone in the basket has a telescope too.
##
## It looks along +Z.

## Just outside the glass, so that no sash bar is in the way.
const EYE := Vector3(0, 1.75, 1.4)
const LOW := Vector2(-0.62, -0.62)
const HIGH := Vector2(0.62, 0.32)

@export var balloon_at: Array = [-26.0, 8.0, 150.0]

var aim := Vector2(0.12, -0.1)
var seen := false

var _tube: Node3D
var _station: PropStation
var _balloon: Node3D
var _aeronaut: Node3D
var _arm: Node3D
var _clock := 0.0
var _held := 0.0


func _ready() -> void:
	remember()
	_tube = pivot(Vector3(0, 1.45, 0))
	var barrel := pivot(Vector3.ZERO, _tube)
	barrel.rotation.x = PI / 2.0
	lathe([Vector2(0, -0.62), Vector2(0.026, -0.62), Vector2(0.03, -0.58), Vector2(0.024, -0.55), Vector2(0.024, -0.36), Vector2(0.036, -0.35), Vector2(0.036, -0.05), Vector2(0.05, -0.04), Vector2(0.05, 0.42), Vector2(0.06, 0.43), Vector2(0.062, 0.5), Vector2(0.054, 0.5), Vector2(0.05, 0.47), Vector2(0, 0.47)], Vector3.ZERO, "haunted_brass", barrel)
	lathe([Vector2(0.0505, 0.0), Vector2(0.0515, 0.02), Vector2(0.0515, 0.34), Vector2(0.0505, 0.36)], Vector3.ZERO, "#3a2416 r0.6", barrel)
	_build_balloon()
	_station = station("Look through the telescope", "[WASD] or [Mouse]  Aim      [Esc]  Step back", Vector3(0.4, 0.5, 0.9), Vector3(0, 1.45, -0.3), EYE, EYE + Vector3.BACK)
	_station.field_of_view = 11.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var moved := (event as InputEventMouseMotion).relative * 0.0004
			_steer(Vector2(moved.x, -moved.y)))
	_station.began.connect(func() -> void:
		_balloon.show()
		_held = 0.0
		set_process(true)
		fact("haunted_attic_telescope"))
	_station.finished.connect(func() -> void:
		_balloon.hide()
		set_process(false))
	_steer(Vector2.ZERO)
	set_process(false)


func _build_balloon() -> void:
	_balloon = pivot(Vector3(balloon_at[0], balloon_at[1], balloon_at[2]))
	var black := "#17141c r1 g0.25"
	lathe([Vector2(0.5, 0), Vector2(1.7, 1.8), Vector2(3.0, 4.2), Vector2(3.5, 6.4), Vector2(3.1, 8.6), Vector2(1.7, 10.2), Vector2(0, 10.7)], Vector3(0, 2.6, 0), black, _balloon)
	for i: int in 8:
		var angle := TAU * i / 8.0
		tube([Vector3(sin(angle) * 0.5, 2.6, cos(angle) * 0.5), Vector3(sin(angle) * 0.62, 0.9, cos(angle) * 0.62)], 0.02, "#2a2320 r1 g0.2", _balloon)
	lathe([Vector2(0.55, 0), Vector2(0.68, 0.9), Vector2(0.72, 0.95), Vector2(0.62, 0.95), Vector2(0.5, 0.1), Vector2(0, 0.1)], Vector3.ZERO, "#4a3524 r1 g0.2", _balloon)
	ball(0.09, Vector3(0.45, 1.5, -0.45), "#ffc070 g6", _balloon)
	var moth := sheet(Vector2(2.6, 2.6), null, Vector3(0, 9.0, -3.62), _balloon)
	var mark := paint(Color("d8c9a0"), 0.5)
	mark.albedo_texture = load(ART + "moth.png") as Texture2D
	mark.emission_texture = mark.albedo_texture
	mark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	moth.material_override = mark
	moth.rotation = Vector3(0.12, PI, 0)
	_aeronaut = pivot(Vector3(0, 0.5, 0), _balloon)
	lathe([Vector2(0.24, 0), Vector2(0.18, 0.6), Vector2(0.21, 0.82), Vector2(0.06, 0.93)], Vector3.ZERO, "#241c22 r1 g0.3", _aeronaut)
	ball(0.13, Vector3(0, 1.05, 0), "#cdb9a0 r1 g0.35", _aeronaut)
	lathe([Vector2(0.24, 0), Vector2(0.14, 0.02), Vector2(0.13, 0.2), Vector2(0, 0.21)], Vector3(0, 1.14, 0), "#17141c r1 g0.2", _aeronaut)
	tube([Vector3(0.05, 1.05, -0.1), Vector3(0.05, 1.03, -0.62)], 0.035, "#c8a050 r0.4 g0.5", _aeronaut)
	tube([Vector3(0.2, 0.8, 0), Vector3(0.26, 0.86, -0.25), Vector3(0.08, 1.0, -0.42)], 0.05, "#241c22 r1 g0.3", _aeronaut)
	_arm = pivot(Vector3(-0.2, 0.8, 0), _aeronaut)
	tube([Vector3.ZERO, Vector3(-0.14, -0.3, 0), Vector3(-0.1, -0.5, -0.05)], 0.05, "#241c22 r1 g0.3", _arm)
	_balloon.hide()


func _steer(by: Vector2) -> void:
	aim = (aim + by).clamp(LOW, HIGH)
	_tube.basis = Basis(Vector3.UP, -aim.x) * Basis(Vector3.RIGHT, -aim.y)
	if _station.in_use():
		var way := Vector3(-sin(aim.x), tan(aim.y), cos(aim.x))
		_station.aim(global_transform * Transform3D(Basis.looking_at(way), EYE))


func _process(delta: float) -> void:
	_clock += delta
	var stick := _station.stick()
	_steer(Vector2(stick.x, -stick.y) * delta * 0.16)
	_balloon.position = Vector3(balloon_at[0], balloon_at[1], balloon_at[2]) + Vector3(sin(_clock * 0.07) * 2.5, sin(_clock * 0.21) * 0.5, 0)
	var way := (_balloon.position + Vector3(0, 1.4, 0) - EYE).normalized()
	var looking := Vector3(-sin(aim.x), tan(aim.y), cos(aim.x)).normalized()
	_held = _held + delta if looking.angle_to(way) < 0.045 else maxf(_held - delta, 0.0)
	_arm.rotation.z = lerpf(_arm.rotation.z, -2.5 + sin(_clock * 6.0) * 0.3 if _held > 2.2 else 0.0, 1.0 - exp(-delta * 5.0))
	if _held > 2.2 and not seen:
		seen = true
		Captions.say(self, "They have a telescope too. They were looking first. They wave.")


func capture() -> Variant:
	return [aim.x, aim.y, seen]


func restore(state: Variant) -> void:
	aim = Vector2(state[0], state[1])
	seen = bool(state[2])
	_steer(Vector2.ZERO)
