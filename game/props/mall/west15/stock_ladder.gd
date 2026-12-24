extends Prop
## The stockroom's rolling ladder, and what is kept on the top shelf.
##
## Now and then one shoe drops on the floor above. Only one. The other is up
## here in a box, still warm. Once it has been set down, the pair is complete.

const Stock := preload("res://game/props/mall/west15/stock.gd")
const HEIGHT := 2.3
const SPEED := 1.0
const REACH := 1.95
const BOX_AT := Vector3(1.35, 2.46, -0.35)
## Along the top shelf: where, and what the label says.
const LABELS: Array[Array] = [
	[-1.8, "Boots, left. Boots, right. Boots, undecided."], [-1.0, "Size 4 to 4. All of them."], [-0.2, "Samples. Do not walk far."], [0.6, "Returned: too quiet."],
]

var place := -1.4
var opened := false
var taken := false
var paired := false

var _ladder: AnimatableBody3D
var _station: PropStation
var _wanted := 0.0
var _lid: Node3D
var _box: Node3D
var _shoe: MeshInstance3D
var _warmth: OmniLight3D
var _held: Held
var _next_drop := 45.0
var _clunk := 0.0


func _ready() -> void:
	remember()
	_ladder = AnimatableBody3D.new()
	_ladder.sync_to_physics = false
	add_child(_ladder)
	Blocks.add_shape(_ladder, "Solid", Vector3(0.46, HEIGHT, 0.2), Vector3(0, HEIGHT / 2.0, 0.12))
	var lean := Vector3(0, HEIGHT, -0.3)
	for side: float in [-0.21, 0.21]:
		tube([Vector3(side, 0.05, 0.34), Vector3(side, 0.05, 0.34) + lean], 0.02, "#f0b040 r0.4 m0.3", _ladder)
		cylinder(0.045, 0.025, Vector3(side, 0.045, 0.34), "#1d1f24 r0.5", _ladder).rotation.z = PI / 2.0
	for i: int in 7:
		box(Vector3(0.42, 0.025, 0.09), Vector3(0, 0.05, 0.34) + lean * ((i + 1) / 8.0), "#8a6a48 r0.7", _ladder)
	_station = PropStation.new()
	_station.name = "Station"
	_station.prompt = "Climb the ladder"
	_station.hint = "[A] [D]  Ride along      [E]  Look"
	_station.position = Vector3(0, 1.1, 0.26)
	_ladder.add_child(_station)
	Blocks.add_shape(_station, "Shape", Vector3(0.5, 2.0, 0.36), Vector3.ZERO)
	_station.view = Marker3D.new()
	_station.view.position = Vector3(0, 1.62, 0.42)
	_station.view.rotation_degrees.x = -14.0
	_station.add_child(_station.view)
	_station.pressed.connect(_pressed)
	_make_box()
	_show()


func capture() -> Variant:
	return {"place": place, "opened": opened, "paired": paired}


func restore(state: Variant) -> void:
	var kept := state as Dictionary
	place = clampf(float(kept.place), -REACH, REACH)
	opened = kept.opened
	paired = kept.paired
	taken = paired
	_show()


func _make_box() -> void:
	_box = pivot(BOX_AT)
	var card := "#8a3a34 r0.85"
	box(Vector3(0.34, 0.008, 0.22), Vector3(0, 0.004, 0), card, _box)
	for side: float in [-1.0, 1.0]:
		box(Vector3(0.34, 0.12, 0.006), Vector3(0, 0.06, side * 0.107), card, _box)
		box(Vector3(0.006, 0.12, 0.208), Vector3(side * 0.167, 0.06, 0), card, _box)
	_lid = pivot(Vector3(0, 0.12, 0), _box)
	rounded(Vector3(0.352, 0.032, 0.232), 0.004, Vector3(0, -0.006, 0), "#e2bda4 r0.8", _lid)
	words("9 1/2 D  ·  OTHER", 0.028, Vector3(0, 0.055, 0.112), Color("f4ead8"), "typed", _box)
	_shoe = Stock.model("shoe_loafer_brown", _box, Vector3(0, 0.012, 0), 82.0)
	_warmth = lamp(BOX_AT + Vector3(0, 0.22, 0.05), Color("ff9a50"), 0.0, 1.1)


func _physics_process(delta: float) -> void:
	if _station.in_use():
		_wanted = lerpf(_wanted, _station.stick().x * SPEED, 1.0 - exp(-5.0 * delta))
	else:
		_wanted = move_toward(_wanted, 0.0, delta * 3.0)
	if absf(_wanted) < 0.01:
		return
	var next := clampf(place + _wanted * delta, -REACH, REACH)
	_clunk += absf(next - place)
	if _clunk > 0.75:
		_clunk = 0.0
		sound("mall_w15_ladder", _ladder.position, -12.0, randf_range(0.95, 1.1))
	place = next
	_ladder.position.x = place


func _process(delta: float) -> void:
	var player := get_tree().get_first_node_in_group(&"player") as Player
	if player == null:
		return
	var here := player.global_position.distance_to(global_position) < 13.0 and absf(player.global_position.y - global_position.y) < 1.5
	if here and opened and not taken:
		_warmth.light_energy = 0.28 + 0.1 * sin(Time.get_ticks_msec() * 0.0011)
	if _held != null and not is_instance_valid(_held):
		_held = null # Thrown away, which is one way to deal with it.
		taken = false
		_show()
	if _held != null and _held.get_parent() is Hands.Dropped:
		_held = null
		_complete(player)
	if not here or paired or taken:
		return
	_next_drop -= delta
	if _next_drop <= 0.0:
		_next_drop = randf_range(100.0, 190.0)
		Sounds.play(player, "mall_w15_drop", Vector3(1.2, 4.0, -1.0), 1.0, randf_range(0.97, 1.03))


## It has been put down. So the other one can be.
func _complete(player: Player) -> void:
	paired = true
	await get_tree().create_timer(2.6, false).timeout
	if not is_inside_tree():
		return
	Sounds.play(player, "mall_w15_drop", Vector3(1.4, 4.0, -1.0), 3.0, 0.94)
	Facts.put("mall_w15.paired")
	await get_tree().create_timer(1.2, false).timeout
	if is_inside_tree():
		get_tree().call_group(&"mall_w15_sign", &"complete")


func at_box() -> bool:
	return absf(place - BOX_AT.x) < 0.42


func _pressed(event: InputEvent) -> void:
	if not event.is_action_pressed(&"interact") or not _station._armed:
		return
	if not at_box():
		var best: Array = LABELS[0]
		for label: Array in LABELS:
			if absf(float(label[0]) - place) < absf(float(best[0]) - place):
				best = label
		Captions.say(self, String(best[1]))
	elif not opened:
		opened = true
		sound("mall_w15_box", BOX_AT, -8.0, 0.85)
		Captions.say(self, "The box is warm. One shoe." if Facts.has("mall_w15.other_foot") else "The box is warm. Inside is one shoe, just taken off.")
		_show(false)
	elif not taken:
		taken = true
		var player := _station.player
		_station.leave()
		_held = _warm_shoe()
		Hands.of(player).take(_held)
		_show()
	else:
		Captions.say(self, "An empty box. It has gone cold.")


func _warm_shoe() -> Held:
	var held := Held.new(&"mall_warm_shoe", "Warm shoe", Vector3(0.1, 0.09, 0.28))
	Stock.model("shoe_loafer_brown", held)
	held.verb = "Listen"
	held.pose = Transform3D(Basis.from_euler(Vector3(0.35, 2.3, 0)), Vector3(0.18, -0.24, -0.45))
	held.on_use = func(by: Player) -> void:
		Captions.say(by, "Footsteps, upstairs. They stop when you do. It seems to be waiting to be set down.")
		Sounds.play(by, "mall_w15_step_stairs_0", Vector3(0, 1.6, 0), -14.0, 0.8)
	return held


func _show(at_once := true) -> void:
	_ladder.position.x = place
	_shoe.visible = not taken
	if not opened or taken:
		_warmth.light_energy = 0.0
	var lid := Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(0, 0.05, 0.135)) if opened else Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 0))
	if at_once:
		_lid.transform = lid
	else:
		create_tween().tween_property(_lid, "transform", lid, 0.5).set_trans(Tween.TRANS_SINE)
