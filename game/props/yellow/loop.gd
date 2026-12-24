class_name YellowLoop
extends Node
## The corridor along the north side, which goes on for longer than it has room to.
##
## Its four turns are the same in every way. Walking east past the middle of the third, the
## player is carried back to the middle of the second and cannot tell. After a few times it
## lets go. Walking west always leads straight out.

const TURNS := 5
const LINE := 3.75 # The middle of the third turn's near lane.

var turns := 0

var _last := Vector2.INF


func _physics_process(_delta: float) -> void:
	var yellow := get_parent() as Yellow
	var at := yellow.walker_at()
	if at == Vector2.INF:
		return
	if not Yellow.LOOP.grow(0.4).has_point(at):
		if not Yellow.QUIET.grow(3.0).has_point(at):
			turns = 0
	elif turns < TURNS and _last.x < LINE and at.x >= LINE and _last.distance_to(at) < 1.0 and at.y > -13.4 \
			and not yellow.is_littered(Yellow.LOOP):
		turns += 1
		yellow.player().carry(Vector3.LEFT * float(Yellow.plan().loop))
		at.x -= float(Yellow.plan().loop)
	_last = at
