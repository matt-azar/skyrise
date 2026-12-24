class_name CathedralNaveWinch
extends Prop
## The winch on the pier by the elevator, and the corona opposite, which it lets down to be lit
## or snuffed by hand. The crown hangs at `corona`, from the winch's origin.

const LOW := 1.02 ## How far above the floor it stops.
const CROWN := ^"../NaveCoronaLow" ## The iron itself is a prop of its own.
const VAULT := 13.7
const PACE := 0.62 ## Meters a second.
const WIDE := 1.0

@export var corona: Array = [1.32, 4.15, 3.25]
@export var wicks: Array = []

var lowered := false
var out: Array[int] = [] ## Candles that are snuffed.

var _crown: Node3D
var _iron: Node3D
var _rod: MeshInstance3D
var _flames: CathedralNaveFlames
var _drum: Node3D
var _use: Interactable
var _hands: Interactable
var _solid: CollisionShape3D
var _moving := false
var _tween: Tween


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.cylinder(0.055, 0.20, Vector3.ZERO, "#33231a r0.6", Vector3(90, 0, 0), 14)
	for i: int in 9: # Rope on the drum
		made.lathe([Vector2(0.055, 0), Vector2(0.066, 0.008), Vector2(0.055, 0.016)], Vector3(0, 0, -0.08 + i * 0.017), "#a5916a r1", Vector3(90, 0, 0), 14)
	made.cylinder(0.012, 0.34, Vector3(0, 0, 0.04), "#25272a r0.55 m0.7", Vector3(90, 0, 0), 8)
	made.box(Vector3(0.022, 0.24, 0.014), Vector3(0, 0.10, 0.20), "#25272a r0.55 m0.7")
	made.cylinder(0.014, 0.12, Vector3(0, 0.21, 0.26), "#8a6a45 r0.5", Vector3(90, 0, 0), 10)
	_drum = pivot(Vector3(0, 1.14, 0))
	part(made.build(), Vector3.ZERO, _drum)
	tube([Vector3(0, 1.14, 0), Vector3(0, 3.6, 0)], 0.008, "#a5916a r1").position.x = 0.06
	_crown = pivot(_hung())
	var points := PackedVector3Array()
	for p: Array in wicks:
		points.append(Vector3(p[0], p[1], p[2]))
	_flames = CathedralNaveFlames.add_to(_crown, points, 0.085)
	_rod = tube([Vector3(0, 0, 0), Vector3(0, 1, 0)], 0.011, "#25272a r0.55 m0.7", _crown)
	_rod.position.y = 1.6
	_solid = CollisionShape3D.new() # Nobody walks through an iron ring.
	var shape := CylinderShape3D.new()
	shape.radius = WIDE
	shape.height = 0.2
	_solid.shape = shape
	_solid.position = Vector3(corona[0], LOW + 0.1, corona[2])
	_solid.disabled = true
	add_child(_solid)
	_use = handle("", Vector3(0.3, 0.5, 0.5), Vector3(0.05, 1.18, 0.06), func(_player: Player) -> void: turn())
	_hands = handle("", Vector3(2.0, 0.5, 2.0), Vector3(corona[0], LOW + 0.25, corona[2]), func(_player: Player) -> void: touch())
	_show()
	FloorManager.when_complete(func() -> void:
		_iron = get_node_or_null(CROWN) as Node3D
		_carry(_crown.position.y))


func _hung() -> Vector3:
	return Vector3(corona[0], corona[1], corona[2])


func turn() -> void:
	if _moving:
		return
	if not lowered and _someone_under():
		Captions.say(self, "Somebody is standing under it.", 2.5)
		return
	lowered = not lowered
	_moving = true
	var to := LOW if lowered else float(corona[1])
	var time := absf(_crown.position.y - to) / PACE
	_solid.set_deferred(&"disabled", true)
	var clicks := loop("loop_cathedral_nave_winch", Vector3(0, 1.14, 0), -6.0)
	clicks.play()
	_tween = create_tween()
	_tween.tween_method(_carry, _crown.position.y, to, time).set_trans(Tween.TRANS_SINE)
	_tween.parallel().tween_property(_drum, ^"rotation:z", _drum.rotation.z + (1.0 if lowered else -1.0) * TAU * 6.0, time).set_trans(Tween.TRANS_SINE)
	_tween.tween_callback(func() -> void:
		_moving = false
		clicks.queue_free()
		sound("cathedral_nave_latch", Vector3(0, 1.14, 0), -4.0)
		_show())
	_name_things()


func _someone_under() -> bool:
	var player := get_tree().get_first_node_in_group(&"player") as Node3D
	if player == null:
		return false
	var at := to_local(player.global_position)
	return Vector2(at.x - float(corona[0]), at.z - float(corona[2])).length() < WIDE + 0.4


func _carry(high: float) -> void:
	_crown.position.y = high
	if _iron != null:
		_iron.global_position = _crown.global_position
	_rod.scale.y = VAULT - high - 1.6


## Snuffs every candle on it, or lights them all.
func touch() -> void:
	if not lowered or _moving:
		return
	var put_out := out.is_empty()
	out.clear()
	sound("cathedral_nave_snuff" if put_out else "cathedral_nave_wick", _crown.position, -4.0)
	for i: int in wicks.size():
		if put_out:
			out.append(i)
		get_tree().create_timer(0.07 * i, false).timeout.connect(func() -> void: _flames.light(i, i not in out))
	if put_out:
		Captions.say(self, "Eighteen, one after another. The roof comes a little closer.", 3.5)
	_name_things()


func _name_things() -> void:
	_use.prompt = "Wind the corona up" if lowered else "Let the corona down"
	_use.enabled = not _moving
	_hands.enabled = lowered and not _moving
	_hands.collision_layer = Interactable.LAYER if _hands.enabled else 0
	_hands.prompt = "Snuff its candles" if out.is_empty() else "Light its candles"


func _show() -> void:
	_carry(LOW if lowered else float(corona[1]))
	_solid.set_deferred(&"disabled", not lowered or _someone_under())
	_name_things()


func capture() -> Variant:
	return {"lowered": lowered, "out": not out.is_empty()}


func restore(state: Variant) -> void:
	lowered = bool((state as Dictionary).get("lowered", false))
	out.clear()
	for i: int in wicks.size():
		if bool((state as Dictionary).get("out", false)):
			out.append(i)
		_flames.light(i, i not in out, true)
	_show()
