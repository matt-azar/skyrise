extends LibDeskProp
## Two inkwells, a pen and a rocker blotter.

var _pen: Node3D
var _rocker: Node3D
var _blots := 0


func _ready() -> void:
	_pen = pivot(Vector3(0, 0.027, 0.045))
	part(Ironwork.join([[Ironwork.rod(Vector3(-0.09, 0, 0), Vector3(0.06, 0, 0), 0.0036, "#6a2a22 r0.35"), Vector3.ZERO], [Ironwork.rod(Vector3(0.06, 0, 0), Vector3(0.095, -0.003, 0), 0.0016, "#c39a4a r0.3 m0.6", 5), Vector3.ZERO]]), Vector3.ZERO, _pen)
	for ink: Array in [[-0.07, "#141c34 r0.2"], [0.07, "#4a141a r0.2"]]:
		cylinder(0.0135, 0.002, Vector3(ink[0], 0.0615, -0.02), ink[1])
	_rocker = pivot(Vector3(0.22, 0.0, 0.0))
	var half: Array[Vector2] = []
	for i: int in 13:
		half.append(Vector2(sin(-0.75 + i * 0.125), 1.0 - cos(-0.75 + i * 0.125)) * 0.075)
	half.append(Vector2(0.051, 0.03))
	half.append(Vector2(-0.051, 0.03))
	part(Ironwork.join([[Shapes.prism(PackedVector2Array(half), 0.055, Blocks.material("#6b4a2c r0.5")), Vector3.ZERO], [Ironwork.box(Vector3(0.1, 0.006, 0.056), 0.002, "#8a6238 r0.5"), Vector3(0, 0.031, 0)],
			[Ironwork.spun([Vector2(0, 0.03), Vector2(0.007, 0.03), Vector2(0.006, 0.042), Vector2(0.014, 0.054), Vector2(0.01, 0.062), Vector2(0, 0.064)] as Array[Vector2], "#c39a4a r0.3 m0.6", 14), Vector3.ZERO]]), Vector3.ZERO, _rocker)
	handle("Dip the pen", Vector3(0.24, 0.1, 0.14), Vector3(0, 0.04, 0), _dip)
	handle("Rock the blotter", Vector3(0.12, 0.08, 0.08), Vector3(0.22, 0.035, 0), _rock)


func _dip(_player: Player) -> void:
	var well := Vector3(-0.07, 0.085, -0.02)
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	move.tween_property(_pen, "transform", Transform3D(Basis(Vector3.BACK, -1.2), well + Vector3(-0.03, 0.06, 0)), 0.3)
	move.tween_property(_pen, "position", well + Vector3(-0.03, 0.035, 0), 0.15)
	move.tween_callback(sound.bind("lib_desk_dip", well, -10.0))
	move.tween_property(_pen, "position", well + Vector3(-0.03, 0.07, 0), 0.2)
	move.tween_property(_pen, "transform", Transform3D(Basis.IDENTITY, Vector3(0, 0.027, 0.045)), 0.35)
	_blots += 1
	if _blots % 3 == 1:
		Captions.say(self, "The ink is fresh. Somebody fills it.", 3.0)


func _rock(_player: Player) -> void:
	var move := create_tween().set_trans(Tween.TRANS_SINE)
	for angle: float in [0.4, -0.4, 0.25, 0.0]:
		move.tween_property(_rocker, "rotation:z", angle, 0.2)
	sound("lib_desk_rock", Vector3(0.22, 0, 0), -10.0)
