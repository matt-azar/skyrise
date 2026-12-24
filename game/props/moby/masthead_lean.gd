class_name MobyMastheadLean
extends Prop
## A place at the gallery's rail to lean and look down at the ship. The origin is on the
## gallery's floor, under the rail, which is ahead along +Z.

var perch: MobyMastheadPerch

var _mount: Node3D
var _time := 0.0


func _ready() -> void:
	_mount = pivot(Vector3(0, 1.42, 0.12))
	perch = MobyMastheadPerch.make(self, "Lean on the rail", "[Mouse]  Look about      [Esc]  Straighten up", Vector3(0.9, 0.22, 0.2), Vector3(0, 1.02, 0), _mount)
	perch.rotation.y = PI
	perch.turn_limit = Vector2(80, 62)
	perch.began.connect(func() -> void:
		_time = 0.0
		sound("moby_masthead_creak", Vector3(0, 1, 0), -16.0, 1.2)
		set_process(true))
	perch.finished.connect(func() -> void: set_process(false))
	set_process(false)


func _process(delta: float) -> void:
	_time += delta # Breathing, with the chin on the arms.
	_mount.position = Vector3(0.012 * sin(_time * 0.5), 1.42 - 0.12 * smoothstep(0.0, 1.5, _time) + 0.006 * sin(_time * 1.3), 0.12)
	_mount.rotation = Vector3(-0.42, PI, 0)
