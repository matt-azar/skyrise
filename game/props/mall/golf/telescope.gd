extends Prop
## A telescope at the round window. It takes no quarters.

const Painter := preload("res://game/props/mall/golf/painter.gd")

var _station: PropStation
var _tube: Node3D
var _way := Vector2(0, -0.05)
var _zoom := 22.0


func _ready() -> void:
	var p := Painter.new()
	p.lathe([Vector2(0.0, 0.0), Vector2(0.24, 0.0), Vector2(0.2, 0.05), Vector2(0.06, 0.1), Vector2(0.045, 1.2), Vector2(0.09, 1.25), Vector2(0.0, 1.28)], Vector3.ZERO, "#3a2c78", 0.9, 18)
	p.hoop(0.045, 0.062, Vector3(0, 0.8, 0), "#35f0e4")
	part(p.commit(Painter.material()), Vector3.ZERO)
	_tube = pivot(Vector3(0, 1.38, 0))
	p = Painter.new()
	p.rod(0.06, 0.46, Vector3(0, 0, -0.08), "#ff7a50", 0.8, Vector3(90, 0, 0), 20)
	p.rod(0.075, 0.12, Vector3(0, 0, -0.33), "#8a90c8", 0.7, Vector3(90, 0, 0), 20)
	p.rod(0.032, 0.14, Vector3(0, 0, 0.2), "#120c2c", 1.0, Vector3(90, 0, 0), 16)
	p.rod(0.04, 0.02, Vector3(0, 0, 0.27), "#8a90c8", 0.7, Vector3(90, 0, 0), 16)
	for z: float in [-0.29, -0.05, 0.14]:
		p.rod(0.069, 0.022, Vector3(0, 0, z), "#c8ccd8", 0.8, Vector3(90, 0, 0), 20)
	p.rod(0.066, 0.012, Vector3(0, 0, -0.392), "#35f0e4", 0.6, Vector3(90, 0, 0), 20)
	p.rod(0.048, 0.006, Vector3(0, 0, -0.398), "#101830", 1.0, Vector3(90, 0, 0), 20)
	p.rod(0.014, 0.2, Vector3(0, 0.1, -0.06), "#3a2c78", 0.9, Vector3(90, 0, 0), 12)
	for z: float in [-0.13, 0.01]:
		p.rod(0.006, 0.05, Vector3(0, 0.072, z), "#c8ccd8", 0.8, Vector3.ZERO, 8)
	for x: float in [-0.078, 0.078]:
		p.rod(0.026, 0.03, Vector3(x, 0, 0), "#8a90c8", 0.7, Vector3(0, 0, 90), 16)
		p.rod(0.011, 0.14, Vector3(x, -0.07, 0), "#3a2c78", 0.9, Vector3.ZERO, 10)
	p.rod(0.028, 0.03, Vector3(0, -0.058, 0.09), "#c8ccd8", 0.8, Vector3(0, 0, 90), 16)
	part(p.commit(Painter.material()), Vector3.ZERO, _tube)
	p = Painter.new()
	p.rod(0.014, 0.18, Vector3(0, 1.245, 0), "#3a2c78", 0.9, Vector3(0, 0, 90), 10)
	for x: float in [-0.078, 0.078]:
		p.rod(0.014, 0.1, Vector3(x, 1.29, 0), "#3a2c78", 0.9, Vector3.ZERO, 10)
	part(p.commit(Painter.material()), Vector3.ZERO)
	_station = station("Look through the telescope", "[Mouse] or [W] [A] [S] [D]  Look around     [Space]  Zoom     [Esc]  Step back", Vector3(0.24, 0.3, 0.62), Vector3(0, 1.38, 0.0), Vector3(0, 1.42, -0.62), Vector3(0, 1.4, -5))
	_station.field_of_view = _zoom
	_station.pressed.connect(_on_pressed)


func _on_pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_turn((event as InputEventMouseMotion).screen_relative * Vector2(-1, -1) * 0.0006 * Settings.mouse_sensitivity)
	elif event.is_action_pressed(&"fire"):
		_zoom = {22.0: 10.0, 10.0: 5.0, 5.0: 22.0}[_zoom]
		_station.field_of_view = _zoom
		sound("mall_golf_torch", Vector3(0, 1.4, 0), -10.0, 0.8)


func _turn(by: Vector2) -> void:
	_way = Vector2(clampf(_way.x + by.x, -0.75, 0.75), clampf(_way.y + by.y, -0.45, 0.4))


func _process(delta: float) -> void:
	if not _station.in_use():
		return
	_turn(_station.stick() * Vector2(-1, -1) * delta * 0.012 * _zoom)
	var turn := Basis.from_euler(Vector3(_way.y, _way.x, 0))
	_tube.basis = turn
	_station.aim(global_transform * Transform3D(turn, Vector3(0, 1.4, -0.72)))
