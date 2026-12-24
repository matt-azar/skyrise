class_name HauntedChevalGlass
extends HauntedSleep
## A tall mirror under black crepe, so that nobody's likeness is kept. Take the
## crepe off and it shows the sewing room, with one more dress form in it than
## the room has.

var covered := true

var _crepe: Node3D
var _use: Interactable
var _glass: HotelBallMirror
var _extra: HauntedGhost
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
		sound("hotel_sheet", Vector3(0, 1.4, 0), -10.0, 0.95)
		if not covered:
			Captions.say(self, "The room, the right way round. Count the dress forms."))
	_extra = HauntedGhost.add_to(self, "stranger")
	_set_covered(true)
	tend(5.0)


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


## Whoever is only in the mirror stands behind the visitor, and is not there.
func _process(_delta: float) -> void:
	var player := visitor()
	if player == null:
		return
	var eye := to_local(player.camera.global_position)
	var is_seen := not covered and eye.z > 0.3 and eye.z < 3.0 and absf(eye.x) < 1.2
	if is_seen and _extra.presence <= 0.0:
		player.camera.cull_mask &= ~HotelBallMirror.ONLY_MIRRORS
		for mesh: Node in _extra.find_children("*", "GeometryInstance3D", true, false):
			(mesh as GeometryInstance3D).layers = HotelBallMirror.ONLY_MIRRORS
		_extra.position = Vector3(eye.x - 0.75, 0, eye.z + 1.6)
		_extra.rotation.y = PI
		_extra.appear(6.0, 0.75)
	elif not is_seen and _extra.presence > 0.0:
		_extra.fade(0.3)
