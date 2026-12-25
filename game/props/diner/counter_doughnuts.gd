extends Prop
## Doughnuts on a stand, under a glass dome that lifts. Somebody fills it again.

const KINDS: Array[String] = ["chocolate", "sugar", "pink", "chocolate", "plain", "pink", "sugar"]
const HIGH := 0.125

var left := KINDS.size()

var _dome: Node3D
var _lids: Interactable
var _take: Interactable
var _shown: Node3D
var is_open := false


func _ready() -> void:
	remember()
	part(DinerCounterMesh.once("cake stand", _build_stand), Vector3.ZERO)
	_shown = pivot(Vector3(0, HIGH, 0))
	_dome = pivot(Vector3(0, HIGH, 0))
	part(DinerCounterMesh.once("cake dome", _build_dome), Vector3.ZERO, _dome)
	_lids = handle("Lift the dome", Vector3(0.28, 0.2, 0.28), Vector3(0, HIGH + 0.09, 0), func(_player: Player) -> void: _set_open(not is_open))
	_take = handle("Take a doughnut", Vector3(0.26, 0.07, 0.26), Vector3(0, HIGH + 0.035, 0), _take_one)
	_set_open(false, true)
	_show()


static func _build_stand(mesh: DinerCounterMesh) -> void:
	mesh.lathe([Vector2(0, 0), Vector2(0.075, 0), Vector2(0.078, 0.004), Vector2(0.06, 0.012), Vector2(0.022, 0.03), Vector2(0.015, 0.06), Vector2(0.02, 0.1), Vector2(0.05, 0.112), Vector2(0.142, 0.116), Vector2(0.148, 0.121), Vector2(0.146, 0.127), Vector2(0.14, 0.124), Vector2(0, 0.123)], Vector3.ZERO, "#f4eddb r0.15", Vector3.ZERO, 36)
	mesh.lathe([Vector2(0.1485, 0.119), Vector2(0.1495, 0.122), Vector2(0.148, 0.1262)], Vector3.ZERO, "#2f9c95 r0.2", Vector3.ZERO, 36)


static func _build_dome(mesh: DinerCounterMesh) -> void:
	mesh.add(Shapes.lathe(PackedVector2Array([Vector2(0.13, 0), Vector2(0.132, 0.06), Vector2(0.122, 0.105), Vector2(0.095, 0.14), Vector2(0.05, 0.16), Vector2(0, 0.166)]), null, 32), Vector3.ZERO, "glass")
	mesh.lathe([Vector2(0.129, 0), Vector2(0.133, 0), Vector2(0.134, 0.004), Vector2(0.131, 0.007)], Vector3.ZERO, "chrome", Vector3.ZERO, 32)
	mesh.lathe([Vector2(0.018, 0.162), Vector2(0.02, 0.166), Vector2(0.008, 0.172), Vector2(0.007, 0.18), Vector2(0.015, 0.19), Vector2(0.012, 0.202), Vector2(0, 0.206)], Vector3.ZERO, "chrome", Vector3.ZERO, 16)


func capture() -> Dictionary:
	return {"left": left, "open": is_open}


func restore(state: Variant) -> void:
	left = int((state as Dictionary).get("left", left))
	_set_open(bool((state as Dictionary).get("open", false)), true)
	_show()


func _set_open(now: bool, instant := false) -> void:
	is_open = now
	var to := Transform3D(Basis.IDENTITY, Vector3(0.0, HIGH, 0.0))
	if now: # It leans against the stand.
		to = Transform3D(Basis(Vector3.BACK, 0.0), Vector3(0.29, 0.001, -0.02))
	_lids.prompt = "Put the dome back" if now else "Lift the dome"
	_lids.position = to.origin + Vector3(0, 0.09, 0)
	_take.enabled = now and left > 0
	_take.collision_layer = Interactable.LAYER if _take.enabled else 0
	if instant:
		_dome.transform = to
		return
	sound("diner_counter_lid", Vector3(0, 0.2, 0), -9.0)
	var over := Transform3D(Basis.IDENTITY, (_dome.position + to.origin) / 2.0 + Vector3(0, 0.2, 0))
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_dome, "transform", over, 0.25)
	tween.tween_property(_dome, "transform", to, 0.3)


func _take_one(player: Player) -> void:
	if left <= 0:
		return
	left -= 1
	Hands.of(player).take(DinerDish.new({"item": "doughnut", "quality": 1.0, "icing": KINDS[left]}))
	sound("diner_counter_paper", Vector3(0, 0.15, 0), -14.0, 1.3)
	_set_open(true, true)
	_show()
	if left == 0:
		Captions.say(self, "That was the last one.")
		await get_tree().create_timer(20.0, false).timeout
		if is_inside_tree():
			Diner.when_unseen(self, Vector3(0, 0.15, 0), _fill)


func _fill() -> void:
	left = KINDS.size()
	_set_open(false, true)
	_show()


func _show() -> void:
	for child: Node in _shown.get_children():
		_shown.remove_child(child)
		child.free()
	if left == 0:
		return
	part(DinerCounterMesh.once("doughnuts %d" % left, func(mesh: DinerCounterMesh) -> void:
		for i: int in left:
			var angle := i * TAU / 5.0 + 0.3
			var at := Vector3(sin(angle) * 0.078, 0.0, cos(angle) * 0.078) if i < 5 else Vector3((i - 5.5) * 0.085, 0.027, 0.01 * (i - 5))
			DinerFountainFood.doughnut(mesh, at, KINDS[i], 1.0, i)), Vector3.ZERO, _shown)
	Blocks.light_from_probes(_shown)
