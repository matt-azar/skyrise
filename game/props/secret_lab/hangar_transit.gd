class_name LabHangarTransit
extends Prop
## A surveyor's transit on the gallery. It looks at the Article, and out of the bay
## doors when they are open.

var _station: PropStation
var _scope: Node3D
var _yaw := 0.0
var _pitch := -0.2


func _ready() -> void:
	_scope = pivot(Vector3(0, 1.42, 0))
	var made := BowlingAssembly.new()
	made.lathe([Vector2(0.022, 0), Vector2(0.026, 0.03), Vector2(0.02, 0.05), Vector2(0.02, 0.2), Vector2(0.034, 0.23), Vector2(0.036, 0.33), Vector2(0.03, 0.33), Vector2(0, 0.31)], Vector3(0, 0, 0.15), "#a9712e r0.3 m0.85", Vector3(-90, 0, 0), 20)
	made.cylinder(0.05, 0.02, Vector3(-0.045, 0, 0), "#a9712e r0.3 m0.85", Vector3(0, 0, 90), 24)
	part(made.build(), Vector3.ZERO, _scope)
	_station = station("Look through the transit", "[W] [A] [S] [D]  or mouse  Look around      [Space]  Closer      [Esc]  Step back", Vector3(0.36, 0.5, 0.4), Vector3(0, 1.3, 0), Vector3(0, 1.46, 0.0), Vector3(0, 1.3, -1))
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_turn(-(event as InputEventMouseMotion).screen_relative * 0.0006 * Settings.mouse_sensitivity)
		elif event.is_action_pressed(&"fire") and _station.is_held():
			_station.field_of_view = 11.0 if _station.field_of_view > 15.0 else 26.0
			sound("plant_detent", Vector3(0, 1.4, 0), -14.0))
	_station.began.connect(func() -> void:
		_scope.hide()
		_station.field_of_view = 26.0)
	_station.finished.connect(func() -> void: _scope.show())
	_turn(Vector2.ZERO)


func _turn(by: Vector2) -> void:
	_yaw = clampf(_yaw + by.x, -1.3, 1.3)
	_pitch = clampf(_pitch + by.y, -0.75, 0.6)
	var way := Basis(Vector3.UP, _yaw) * Basis(Vector3.RIGHT, _pitch)
	_scope.basis = way
	_station.view.transform = _station.transform.affine_inverse() * Transform3D(way, Vector3(0, 1.46, 0) + way * Vector3(0, 0, -0.22))


func _process(delta: float) -> void:
	if _station.in_use():
		var stick := _station.stick()
		if stick != Vector2.ZERO:
			_turn(Vector2(-stick.x, -stick.y) * delta * 0.4)
