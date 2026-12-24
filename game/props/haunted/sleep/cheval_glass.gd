class_name HauntedChevalGlass
extends HauntedSleep
## A tall mirror under black crepe, so that nobody's likeness is kept. Take the
## crepe off and it shows the sewing room.

var covered := true

var _crepe: Node3D
var _use: Interactable
var _glass: HotelBallMirror
var _tilt: Node3D


func _ready() -> void:
	remember()
	_tilt = pivot(Vector3(0, 1.0, 0))
	_tilt.rotation.x = -0.05
	var frame := pivot(Vector3.ZERO, _tilt)
	for side: float in [-1.0, 1.0]:
		rounded(Vector3(0.05, 1.56, 0.04), 0.014, Vector3(side * 0.31, 0, 0), "haunted_wood", frame)
		rounded(Vector3(0.67, 0.05, 0.04), 0.014, Vector3(0, side * 0.77, 0), "haunted_wood", frame)
	box(Vector3(0.6, 1.5, 0.012), Vector3(0, 0, -0.012), "haunted_wood", frame)
	fuse(frame)
	_glass = HotelBallMirror.new()
	_glass.wide = 0.57
	_glass.high = 1.49
	_glass.reach = 3.2
	_glass.dots = 380
	_glass.position.z = 0.006
	_tilt.add_child(_glass)
	_crepe = pivot(Vector3(0, 1.8, 0))
	part(draped(Vector2(0.68, 0.07), 0.05, 1.45, 0.012, cloth("#100e12 r1"), 4.0, 26), Vector3.ZERO, _crepe)
	_use = handle("", Vector3(0.66, 1.5, 0.12), Vector3(0, 1.0, 0.03), func(_player: Player) -> void:
		_set_covered(not covered)
		sound("hotel_sheet", Vector3(0, 1.4, 0), -10.0, 0.95))
	_set_covered(true)


func capture() -> Variant:
	return covered


func restore(state: Variant) -> void:
	_set_covered(bool(state))


func _set_covered(now: bool) -> void:
	covered = now
	_crepe.visible = now
	_glass.visible = not now
	_glass.process_mode = Node.PROCESS_MODE_DISABLED if now else Node.PROCESS_MODE_INHERIT
	_use.prompt = "Take off the crepe" if now else "Cover the mirror"
