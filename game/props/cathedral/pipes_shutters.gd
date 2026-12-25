class_name CathedralPipesShutters
extends Prop
## Swell shutters across the arches between a chamber and the organ. Shut, the pipes behind them whisper. The
## lever works them by hand, and `organ_swell` {"open": 0 to 1} would from the console.

const SLATS := 9
const TOP := 3.02
const LOW := 1.18
const THROW := 1.35

@export var arches: Array = [-0.775, 0.775]
@export var wide := 1.34
@export var lever_at := Vector3(1.72, 1.15, 0.12)

var open := 0.0

var _slats: MultiMeshInstance3D
var _lever: Node3D
var _handle: Interactable
var _move: Tween


func _ready() -> void:
	remember()
	var still: Array[Transform3D] = []
	still.resize(SLATS * arches.size())
	still.fill(Transform3D.IDENTITY)
	var pitch := (TOP - LOW) / SLATS
	_slats = CathedralPipesKit.many(self, Blocks.rounded_mesh(Vector3(wide, pitch + 0.012, 0.03), 0.008, "#8a6a45 r0.6"), still)
	for x: float in arches: # A rod joins them, so that they turn together.
		cylinder(0.009, TOP - LOW - 0.1, Vector3(x + wide / 2.0 - 0.1, (TOP + LOW) / 2.0, 0.045), "#25272a r0.55 m0.7")
	_lever = pivot(lever_at)
	box(Vector3(0.035, 0.62, 0.022), Vector3(0, 0.31, 0), "#25272a r0.55 m0.7", _lever)
	ball(0.035, Vector3(0, 0.64, 0), "#a8843f r0.32 m0.9", _lever)
	_handle = handle("", Vector3(0.26, 0.6, 0.5), lever_at + Vector3(0, 0.5, 0.1), func(_player: Player) -> void: work(0.0 if open > 0.5 else 1.0))
	_show(0.0)
	var here := Cathedral.of(self)
	if here != null:
		here.news.connect(func(what: StringName, about: Dictionary) -> void:
			if what == &"organ_swell":
				_show(clampf(float(about.get("open", open)), 0.0, 1.0)))


func capture() -> Variant:
	return open


func restore(state: Variant) -> void:
	_show(1.0 if float(state) > 0.5 else 0.0)


func work(goal: float) -> void:
	if _move != null:
		_move.kill()
	sound("cathedral_pipes_shutters", Vector3(0, 2.0, 0), -6.0, 1.0 if goal > 0.5 else 0.9)
	_move = create_tween()
	_move.tween_method(_show, open, goal, 0.7).set_trans(Tween.TRANS_SINE)


func _show(now: float) -> void:
	open = now
	_handle.prompt = "Shut the swell shutters" if now > 0.5 else "Open the swell shutters"
	_lever.rotation.x = 0.55 - 1.1 * now
	var pitch := (TOP - LOW) / SLATS
	for a: int in arches.size():
		for i: int in SLATS:
			_slats.multimesh.set_instance_transform(a * SLATS + i, Transform3D(Basis(Vector3.RIGHT, -THROW * now - 0.13), Vector3(float(arches[a]), LOW + pitch * (i + 0.5), 0)))
