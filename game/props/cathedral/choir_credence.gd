extends Prop
## The side table by the altar, with a ewer and a basin. Whoever dresses the altar
## washes their hands first.

const PEWTER := "#b9b6ab r0.3 m0.8"
const TOP := 0.86
const BASIN := Vector3(-0.12, TOP, 0.21)

var _water: MeshInstance3D
var _ewer: Node3D


func _ready() -> void:
	# The basin, the ewer and a folded towel on a linen cloth
	rounded(Vector3(0.72, 0.004, 0.424), 0.0015, Vector3(0, TOP + 0.002, 0.212), "#dcd7ca r0.95")
	rounded(Vector3(0.72, 0.14, 0.004), 0.0015, Vector3(0, TOP - 0.066, 0.424), "#dcd7ca r0.95")
	box(Vector3(0.72, 0.010, 0.0015), Vector3(0, TOP - 0.118, 0.4268), "#b28840 r0.6 m0.3")
	lathe([Vector2(0, 0.004), Vector2(0.07, 0.004), Vector2(0.075, 0.012), Vector2(0.105, 0.028), Vector2(0.135, 0.055), Vector2(0.165, 0.062), Vector2(0.166, 0.067), Vector2(0.13, 0.060), Vector2(0.10, 0.034), Vector2(0.06, 0.018), Vector2(0, 0.016)], BASIN, PEWTER)
	_ewer = pivot(Vector3(0.20, TOP + 0.004, 0.16))
	_ewer.rotation.y = 0.5
	lathe([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.046, 0.008), Vector2(0.026, 0.020), Vector2(0.022, 0.034), Vector2(0.048, 0.062), Vector2(0.062, 0.100), Vector2(0.056, 0.140), Vector2(0.032, 0.180), Vector2(0.026, 0.215), Vector2(0.034, 0.245), Vector2(0.030, 0.246), Vector2(0, 0.225)], Vector3.ZERO, PEWTER, _ewer)
	tube([Vector3(0.030, 0.225, 0), Vector3(0.070, 0.235, 0), Vector3(0.100, 0.190, 0), Vector3(0.088, 0.125, 0), Vector3(0.058, 0.090, 0)], 0.006, PEWTER, _ewer)
	tube([Vector3(-0.055, 0.110, 0), Vector3(-0.085, 0.140, 0), Vector3(-0.095, 0.185, 0), Vector3(-0.118, 0.215, 0)], 0.008, PEWTER, _ewer)
	for i: int in 3:
		rounded(Vector3(0.13 - i * 0.003, 0.014, 0.20), 0.006, Vector3(0.355 - 0.03, TOP + 0.011 + i * 0.014, 0.29), "#e4e0d4 r0.95")
	_water = cylinder(0.105, 0.003, BASIN + Vector3(0, 0.036, 0), "#8fa4ab r0.05 m0.3")
	_water.hide()
	handle("Wash your hands", Vector3(0.62, 0.34, 0.36), Vector3(0.03, TOP + 0.16, 0.22), func(_player: Player) -> void: _pour())


func _pour() -> void:
	if _water.visible:
		return
	sound("cathedral_choir_water", BASIN, -4.0)
	_water.show()
	_water.scale = Vector3(0.6, 1, 0.6)
	var home := _ewer.transform
	var tween := create_tween()
	tween.tween_property(_ewer, ^"transform", Transform3D(Basis(Vector3.UP, 0.3) * Basis(Vector3.BACK, 1.1), BASIN + Vector3(0.20, 0.16, 0)), 0.4).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_water, ^"scale", Vector3.ONE, 1.2)
	tween.tween_property(_ewer, ^"transform", home, 0.5).set_trans(Tween.TRANS_SINE)
	tween.tween_interval(3.0)
	tween.tween_callback(_water.hide)
