extends Prop
## A chart, photograph or map on the wall. It can be looked at closely, and moved along with the mouse.

@export var texture := ""
@export var width := 1.0
@export var height := 0.7
@export var title := "chart"
## How far away the eyes are, for the closest look.
@export var close := 0.42

var _station: PropStation
var _off := Vector2.ZERO


func _ready() -> void:
	var is_photo := texture.begins_with("photo")
	if is_photo:
		rounded(Vector3(width + 0.03, height + 0.03, 0.022), 0.005, Vector3(0, 0, 0.009), "#2a2d2e r0.6")
	else: # Charts hang from a batten, a little proud of the wall.
		box(Vector3(width + 0.02, height + 0.02, 0.006), Vector3(0, 0, 0.009), "#e8e2d0 r0.9")
		for y: float in [-1.0, 1.0]:
			rounded(Vector3(width + 0.06, 0.022, 0.024), 0.007, Vector3(0, y * (height / 2.0 + 0.005), 0.014), "#b4b9bb r0.38 m0.75")
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://art/textures/moon_lab/%s.jpg" % texture)
	look.roughness = 0.35 if is_photo else 0.85
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = look
	part(sheet, Vector3(0, 0, 0.021 if is_photo else 0.0135))
	_station = station("Look at the " + title, "[Mouse] or [W] [A] [S] [D]  Look around     [Esc]  Step back", Vector3(width, height, 0.05), Vector3(0, 0, 0.02), Vector3(0, 0, _far()), Vector3.ZERO)
	_station.field_of_view = 55.0
	_station.pressed.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			_move((event as InputEventMouseMotion).screen_relative * Vector2(0.0009, -0.0009)))
	_station.began.connect(func() -> void:
		_off = Vector2.ZERO
		set_process(true))
	_station.finished.connect(set_process.bind(false))
	set_process(false)


func _far() -> float:
	return maxf(close, minf(height * 0.95, width * 0.62))


func _move(by: Vector2) -> void:
	_off = (_off + by).clamp(-Vector2(width, height) * 0.36, Vector2(width, height) * 0.36)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_move(Vector2(stick.x, -stick.y) * delta * 0.35)
	var near := lerpf(_far(), close, clampf(_off.length() * 5.0, 0.0, 1.0))
	_station.aim(global_transform * Transform3D(Basis.IDENTITY, Vector3(_off.x, _off.y, near)))
