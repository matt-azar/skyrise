class_name LibStacksBlind
extends Prop
## A roller blind on a window. Pull its ring to draw it or let it up.

const TOP := 3.38
const LONG := 2.44

@export var drawn := 1.0

var _cloth: Node3D
var _ring: Node3D
var _hidden: OccluderInstance3D
var _hold: Interactable


func _ready() -> void:
	remember()
	_cloth = pivot(Vector3(0, TOP + 0.03, 0.075))
	box(Vector3(0.8, 1.0, 0.004), Vector3(0, -0.5, 0), "#35463f r0.95", _cloth)
	_ring = pivot(Vector3(0, TOP, 0.08))
	rounded(Vector3(0.8, 0.028, 0.016), 0.006, Vector3.ZERO, "lib_oak_dark_loose", _ring)
	tube([Vector3(0, -0.01, 0.01), Vector3(0, -0.13, 0.01)], 0.0025, "#cfc4a8 r0.8", _ring)
	var loop_at: Array[Vector3] = []
	for i: int in 13:
		loop_at.append(Vector3(sin(TAU * i / 12.0) * 0.016, -0.146 + cos(TAU * i / 12.0) * 0.016, 0.01))
	tube(loop_at, 0.003, "lib_brass_loose", _ring)
	_hold = handle("", Vector3(0.7, 0.3, 0.1), Vector3(0, -0.02, 0.02), func(_player: Player) -> void: pull(), _ring)
	var sheet := QuadOccluder3D.new()
	sheet.size = Vector2(0.76, 2.4)
	_hidden = OccluderInstance3D.new()
	_hidden.occluder = sheet
	_hidden.position = Vector3(0, 2.2, 0.03)
	add_child(_hidden)
	_show(drawn)


func capture() -> Variant:
	return drawn


func restore(state: Variant) -> void:
	_show(clampf(float(state), 0.0, 1.0))


func pull() -> void:
	var to := 0.12 if drawn > 0.5 else 1.0
	sound("lib_stacks_blind", Vector3(0, 2.2, 0.1), -8.0, 1.0 if to < 0.5 else 0.8)
	_hidden.visible = false
	create_tween().set_trans(Tween.TRANS_SINE).tween_method(_show, drawn, to, 0.55 if to < 0.5 else 1.0)


## A blind that is up still hangs low enough to be reached.
func _show(now: float) -> void:
	drawn = now
	var down := maxf(now, 0.12) * LONG
	_cloth.scale.y = down
	_ring.position.y = TOP + 0.03 - down
	_hold.position.y = -0.02 if now > 0.5 else -0.55
	var tall := 0.3 if now > 0.5 else 1.1
	((_hold.get_node(^"Shape") as CollisionShape3D).shape as BoxShape3D).size.y = tall
	_hold.prompt = "Let the blind up" if now > 0.5 else "Pull the blind down"
	_hidden.visible = now > 0.99
