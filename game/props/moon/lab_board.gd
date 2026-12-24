extends Prop
## The chalkboard. Wiping it brings back what was under it, which is how chalkboards are here.

const SIDES: Array[String] = ["chalk_tonight", "chalk_ring", "chalk_golf"]
const SIZE := Vector2(1.96, 1.1)

var side := 0
var _look: StandardMaterial3D
var _eraser: Node3D
var _handle: Interactable
var _is_busy := false


func _ready() -> void:
	var sheet := QuadMesh.new()
	sheet.size = SIZE
	_look = StandardMaterial3D.new()
	_look.roughness = 0.95
	_look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	sheet.material = _look
	part(sheet, Vector3(0, 0.6, 0.0185))
	_eraser = pivot(Vector3(0, 0.6, 0.05))
	rounded(Vector3(0.16, 0.07, 0.045), 0.01, Vector3.ZERO, "#3a3d3c r0.9", _eraser)
	_eraser.hide()
	_handle = handle("Wipe the board", Vector3(SIZE.x, SIZE.y, 0.08), Vector3(0, 0.6, 0.03), func(_player: Player) -> void: _wipe())
	remember()
	_show(side)


func _show(which: int) -> void:
	side = posmod(which, SIDES.size())
	_look.albedo_texture = load("res://art/textures/moon_lab/%s.jpg" % SIDES[side])


func _wipe() -> void:
	if _is_busy:
		return
	_is_busy = true
	_eraser.show()
	sound("moon_lab_wipe", _eraser.position, -6.0)
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void: _eraser.position = Vector3(lerpf(-0.8, 0.8, 0.5 - 0.5 * cos(t * TAU * 1.5)), lerpf(1.0, 0.2, t), 0.05), 0.0, 1.0, 1.3)
	tween.parallel().tween_property(_look, ^"albedo_color", Color(0.55, 0.62, 0.58), 0.9)
	tween.tween_callback(func() -> void: _show(side + 1))
	tween.tween_property(_look, ^"albedo_color", Color.WHITE, 0.7)
	tween.tween_callback(func() -> void:
		_eraser.hide()
		_is_busy = false)


func capture() -> Variant:
	return side


func restore(state: Variant) -> void:
	_show(int(state))
