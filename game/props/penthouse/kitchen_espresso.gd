extends PenthouseKitchenProp
## A tall brass boiler with a lever on its front. It makes coffee in a cup, and
## its steam arm warms milk.

const SPOT := Vector3(0, 0.055, 0.2)
const SPOUT := 0.2

var _cup: Held
var _cup_handle: Interactable
var _lever_handle: Interactable
var _arm_handle: Interactable
var _lever: Node3D
var _stream: MeshInstance3D
var _needle: Node3D
var _steam: CPUParticles3D
var _busy := false


func _ready() -> void:
	_lever = pivot(Vector3(0, 0.36, 0.17))
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(0, 0, 0), Vector3(0, 0.04, 0.03), Vector3(0, 0.18, 0.045)], 0.007, "pent_brass"), Vector3.ZERO],
		[PenthouseLarder.orb(Vector3(0.034, 0.06, 0.034), "#22160e r0.35", 14), Vector3(0, 0.2, 0.046)]]), Vector3.ZERO, _lever)
	_needle = pivot(Vector3(0, 0.56, 0.149))
	box(Vector3(0.003, 0.03, 0.002), Vector3(0, 0.011, 0), "#8a2018 r0.5", _needle)
	_needle.rotation.z = 0.6
	_stream = cylinder(0.003, 0.09, Vector3(0, 0.16, 0.2), "#2a1408 r0.1")
	_stream.hide()
	_steam = PenthouseLarder.steam(self, Vector3(0.2, 0.17, 0.16))
	_cup_handle = handle("", Vector3(0.14, 0.13, 0.13), SPOT + Vector3(0, 0.05, 0), _use_cup)
	_lever_handle = handle("Pull the lever", Vector3(0.09, 0.26, 0.12), Vector3(0, 0.47, 0.22), func(_player: Player) -> void: _brew())
	_arm_handle = handle("", Vector3(0.09, 0.24, 0.12), Vector3(0.2, 0.26, 0.15), _use_arm)
	keep_fresh()


func _refresh() -> void:
	var held := Hands.carried(self)
	var full := _cup != null and float(_cup.data.level) > 0.0
	_cup_handle.enabled = not _busy
	_lever_handle.enabled = not _busy
	_arm_handle.enabled = not _busy
	if _cup == null:
		_cup_handle.prompt = "Put your cup under it" if PenthouseLarder.can_fill(held) and held.id == &"cup" else "Put a cup under it"
	else:
		_cup_handle.prompt = "Take the coffee" if full else "Take the cup"
	_arm_handle.prompt = "Add hot milk" if held != null and held.id == &"cup" and held.data.drink == "coffee" else "Let out some steam"


func _use_cup(player: Player) -> void:
	var hands := Hands.of(player)
	sound("penthouse_kitchen_china", SPOT, -12.0)
	if _cup != null:
		var cup := _cup
		_cup = null
		remove_child(cup)
		hands.take(cup)
	else:
		if PenthouseLarder.can_fill(hands.item) and hands.item.id == &"cup":
			_cup = hands.give()
			_cup.data.erase("dirty")
		else:
			_cup = PenthouseLarder.cup()
		add_child(_cup)
		_cup.transform = Transform3D(Basis(Vector3.UP, 0.6), SPOT)
		Blocks.light_from_probes(_cup)
	_refresh()


func _brew() -> void:
	_busy = true
	_refresh()
	var pull := create_tween()
	pull.tween_property(_lever, "rotation:x", 1.5, 0.5).set_trans(Tween.TRANS_SINE)
	pull.parallel().tween_property(_needle, "rotation:z", -1.2, 0.8)
	sound("penthouse_kitchen_espresso", Vector3(0, 0.3, 0.1), -6.0)
	await pause(0.9)
	if not is_inside_tree():
		return
	if _cup == null:
		Captions.say(self, "Coffee, straight into the tray.")
	_stream.show()
	if _cup != null and float(_cup.data.level) < 0.1:
		var fill := create_tween()
		fill.tween_method(func(level: float) -> void: PenthouseLarder.pour(_cup, "coffee", level), 0.05, 0.8, 2.6)
	await pause(2.7)
	if not is_inside_tree():
		return
	_stream.hide()
	var rest := create_tween()
	rest.tween_property(_lever, "rotation:x", 0.0, 0.9).set_trans(Tween.TRANS_SINE)
	rest.parallel().tween_property(_needle, "rotation:z", 0.6, 1.5)
	_busy = false
	_refresh()


func _use_arm(player: Player) -> void:
	var held := Hands.of(player).item
	_steam.emitting = true
	sound("penthouse_kitchen_steam", Vector3(0.2, 0.2, 0.15), -10.0)
	if held != null and held.id == &"cup" and held.data.drink == "coffee":
		PenthouseLarder.pour(held, "milky", minf(float(held.data.level) + 0.25, 1.0))
		Hands.of(player).describe()
	await pause(1.4)
	if is_inside_tree():
		_steam.emitting = false
