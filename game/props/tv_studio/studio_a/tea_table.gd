extends Prop
## The interview table's tea: hot, always, and enough for two.

const TOP := 0.445
const CUPS: Array[Vector3] = [Vector3(-0.27, TOP, 0.12), Vector3(0.27, TOP, 0.12)]

var _level: Array[float] = [0.0, 0.0]
var _cups: Array[Held] = [null, null]
var _picks: Array[Interactable] = [null, null]
var _pot: Node3D
var _busy := false


func _ready() -> void:
	remember()
	var tray := lathe([Vector2(0, 0), Vector2(0.2, 0), Vector2(0.215, 0.014), Vector2(0.21, 0.014), Vector2(0.196, 0.006), Vector2(0, 0.006)], Vector3(0, TOP, -0.12), "#b08a45 r0.5 m0.5")
	tray.name = "Tray"
	_pot = pivot(Vector3(-0.05, TOP + 0.007, -0.12))
	var pot := StudioA.tea_part(["tea_set_01_teapot_01", "tea_set_01_teapot_01_lid"])
	_pot.add_child(pot)
	var sugar := StudioA.tea_part(["tea_set_01_sugar_cup_01", "tea_set_01_sugar_cup_01_lid"])
	sugar.position = Vector3(0.12, TOP + 0.006, -0.1)
	sugar.rotation.y = 0.7
	add_child(sugar)
	handle("Pour the tea", Vector3(0.2, 0.17, 0.26), Vector3(-0.05, TOP + 0.1, -0.12), func(_player: Player) -> void: _pour())
	for i: int in 2:
		var saucer := StudioA.tea_part(["tea_set_01_saucer_circular_03"])
		saucer.position = CUPS[i]
		add_child(saucer)
		_set_cup(i, 0.0)
		handle("Put the cup back", Vector3(0.16, 0.03, 0.16), CUPS[i], func(player: Player) -> void:
			if _cups[i] == null and Hands.has(self, "teacup"):
				Hands.of(player).discard()
				sound("tv_china", CUPS[i], -10.0)
				_set_cup(i, 0.0)).set_meta(&"saucer", i)


func capture() -> Variant:
	return _level


func restore(state: Variant) -> void:
	for i: int in 2:
		_set_cup(i, float(state[i]))


func _set_cup(i: int, tea: float) -> void:
	if _cups[i] != null:
		_cups[i].queue_free()
		_picks[i].queue_free()
	_level[i] = tea
	var held := StudioA.cup(tea)
	held.position = CUPS[i] + Vector3.UP * 0.006
	held.rotation.y = -0.6 if i == 0 else 0.6
	add_child(held)
	Blocks.light_from_probes(held)
	_cups[i] = held
	_picks[i] = handle("Pick up the " + held.title.to_lower(), Vector3(0.13, 0.09, 0.13), CUPS[i] + Vector3.UP * 0.06, func(player: Player) -> void:
		if _busy:
			return
		sound("tv_china", CUPS[i], -10.0, 1.1)
		_cups[i] = null
		_picks[i].queue_free()
		_picks[i] = null
		_level[i] = 0.0
		Hands.of(player).take(held))


## Fills each cup that is there and not full, one after the other.
func _pour() -> void:
	if _busy:
		return
	var any := false
	_busy = true
	var home := _pot.transform
	for i: int in 2:
		if _cups[i] == null or _level[i] >= 1.0:
			continue
		any = true
		var side := signf(CUPS[i].x)
		# The spout points along the pot's +Z.
		var tilt := Transform3D(Basis(Vector3.UP, side * PI / 2.0), CUPS[i] + Vector3(-side * 0.17, 0.15, 0))
		var ready := create_tween()
		ready.tween_method(_move_pot.bind(_pot.transform, tilt), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		await ready.finished
		var tipped := tilt * Transform3D(Basis(Vector3.RIGHT, 0.75), Vector3.ZERO)
		sound("tv_tea_pour", CUPS[i], -8.0)
		var tip := create_tween()
		tip.tween_method(_move_pot.bind(tilt, tipped), 0.0, 1.0, 0.35)
		await tip.finished
		var from := _pot.to_global(Vector3(0, 0.105, 0.135))
		var to := to_global(CUPS[i] + Vector3.UP * 0.03)
		var stream := tube([to_local(from), to_local(from).lerp(to_local(to), 0.35) + Vector3.UP * 0.012, to_local(to)], 0.0035, "#8a4a1c r0.05 a0.85")
		await get_tree().create_timer(1.4, false).timeout
		stream.queue_free()
		if _cups[i] != null:
			_set_cup(i, 1.0)
		var back := create_tween()
		back.tween_method(_move_pot.bind(tipped, tilt), 0.0, 1.0, 0.3)
		await back.finished
	if any:
		var rest := create_tween()
		rest.tween_method(_move_pot.bind(_pot.transform, home), 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE)
		await rest.finished
		fact("tv_poured_tea")
	else:
		Captions.say(self, "Both cups are full.")
	_busy = false


func _move_pot(share: float, from: Transform3D, to: Transform3D) -> void:
	_pot.transform = from.interpolate_with(to, share)
