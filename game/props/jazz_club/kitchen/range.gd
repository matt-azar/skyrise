class_name LullKitchenRange
extends Prop
## Mrs. Tibbs's range: six gas rings with a waffle iron, a deep skillet, a small pan, grits,
## coffee and syrup on them, and an oven for biscuits. Food cooks only while the player is
## near, so nothing burns behind anybody's back.

enum { IRON, SKILLET, FRYING, GRITS, COFFEE, SYRUP }

const TOP := 0.945
const RINGS: Array[Vector3] = [Vector3(-0.62, TOP, 0.14), Vector3(-0.08, TOP, 0.14), Vector3(0.46, TOP, 0.14), Vector3(-0.62, TOP, -0.17), Vector3(-0.08, TOP, -0.19), Vector3(0.46, TOP, -0.17)]
const NAMES: Array[String] = ["under the waffle iron", "under the skillet", "under the small pan", "under the grits", "under the coffee", "under the syrup"]
const BAKES_IN := 28.0
## The tray comes out a little way with the door.
const TRAY_IN := 0.08
const TRAY_OUT := 0.34

var lit: Array[bool] = [false, false, false, false, false, false]
var pans: Array[LullKitchenPan] = []
var oven_lit := false
var oven_open := false
var baked := 0.0
var biscuits := 6

var _flames: Array[MeshInstance3D] = []
var _taps: Array[Node3D] = []
var _tap_handles: Array[Interactable] = []
var _gas: AudioStreamPlayer3D
var _glow: OmniLight3D
var _door: Node3D
var _door_handle: Interactable
var _tray: Node3D
var _tray_handle: Interactable
var _oven_fire: MeshInstance3D
var _shown := -1
var _time := 0.0
var _was_near := false


func _ready() -> void:
	remember()
	for i: int in 6:
		var flame := part(PenthouseLarder.cached("lull_flame", _flame_mesh), RINGS[i] - Vector3(0, 0.034, 0))
		flame.hide()
		_flames.append(flame)
		_add_tap(Vector3(-0.72 + i * 0.2, 0.83, 0.365), i)
	_add_tap(Vector3(0.72, 0.83, 0.365), 6)
	pans.assign([LullKitchenIron.new(), LullKitchenSkillet.new(), LullKitchenFryingPan.new(), LullKitchenPots.Grits.new(), LullKitchenPots.Coffee.new(), LullKitchenPots.Syrup.new()])
	for i: int in 6:
		pans[i].settle(self, RINGS[i])
	_gas = loop("loop_jazz_kitchen_gas", Vector3(0, 0.95, 0.1), -20.0, 9.0)
	_glow = lamp(Vector3(-0.08, 1.02, 0.42), Color("8fb0ff"), 0.35, 1.7)
	_add_oven()
	Blocks.light_from_probes(self)
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(_look_about)
	add_child(clock)
	_show()


## A slow puff over something hot.
static func wisp(parent: Node3D, at: Vector3, wide: float, amount: int, tint := Color(0.93, 0.9, 0.85)) -> CPUParticles3D:
	var puffs := HotelFood.steam(parent, at, wide, amount, 0.3)
	puffs.color = tint
	# Without this, puffs that are still to come show as black spots.
	((puffs.mesh as QuadMesh).material as StandardMaterial3D).billboard_keep_scale = true
	puffs.emitting = false
	return puffs


static func _flame_mesh() -> Mesh:
	var parts: Array = []
	for i: int in 16:
		var angle := TAU * i / 16.0
		parts.append([PenthouseLarder.turned([Vector2(0, 0), Vector2(0.007, 0.006), Vector2(0.005, 0.017), Vector2(0, 0.032)], "#3a76ff r1 g2.4 a0.75", 6), Transform3D(Basis(Vector3(-sin(angle), 0, cos(angle)), -0.55), Vector3(cos(angle), 0, sin(angle)) * 0.055)])
	return PenthouseLarder.gather(parts)


func _add_tap(at: Vector3, which: int) -> void:
	var tap := pivot(at)
	part(PenthouseLarder.cached("lull_gas_tap", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.disc(0.026, 0.01, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.003))],
		[PenthouseLarder.disc(0.009, 0.04, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0, 0.02))],
		[PenthouseLarder.slab(Vector3(0.017, 0.058, 0.015), 0.006, "#141214 r0.25"), Vector3(0, 0, 0.044)], [PenthouseLarder.slab(Vector3(0.004, 0.02, 0.002), 0.0008, "#e6dabd r0.4"), Vector3(0, 0.017, 0.052)]])), Vector3.ZERO, tap)
	_taps.append(tap)
	_tap_handles.append(handle("", Vector3(0.12, 0.1, 0.09), at + Vector3(0, 0, 0.03), func(_player: Player) -> void: turn(which)))


## Lights a ring or puts it out. 6 is the oven.
func turn(which: int) -> void:
	var now := not (oven_lit if which == 6 else lit[which])
	if which == 6:
		oven_lit = now
	else:
		lit[which] = now
	sound("jazz_kitchen_ignite" if now else "click", _taps[which].position, -9.0 if now else -14.0, randf_range(0.95, 1.05))
	_show()


func wake() -> void:
	set_process(true)
	_refresh()


func _show() -> void:
	for i: int in 6:
		_flames[i].visible = lit[i]
		_tap_handles[i].prompt = ("Put out the ring " if lit[i] else "Light the ring ") + NAMES[i]
	for i: int in 7:
		create_tween().tween_property(_taps[i], "rotation:z", -PI / 2.0 if (oven_lit if i == 6 else lit[i]) else 0.0, 0.15)
	_tap_handles[6].prompt = "Turn off the oven" if oven_lit else "Light the oven"
	_glow.visible = lit.has(true)
	_oven_fire.visible = oven_lit
	var burning := lit.has(true) or oven_lit
	if is_inside_tree() and burning != _gas.playing:
		if burning:
			_gas.play()
		else:
			_gas.stop()
	_show_biscuits()
	wake()


func _process(delta: float) -> void:
	_time += delta
	var busy := oven_lit
	for i: int in 6:
		if lit[i]:
			_flames[i].scale.y = 1.0 + 0.16 * sin(_time * 23.0 + i * 2.0) * sin(_time * 9.0 + i)
		if lit[i] or pans[i].is_warm():
			busy = true
			pans[i].cook(delta, lit[i])
	if oven_lit and biscuits > 0 and baked < 2.0:
		var was := baked
		baked = minf(baked + delta / BAKES_IN * (0.4 if oven_open else 1.0), 2.0)
		if was < 0.92 and baked >= 0.92:
			Captions.say(self, "The biscuits smell ready.")
		_show_biscuits()
	if not busy:
		set_process(false)


func _look_about() -> void:
	var near := HotelFood.is_near(self, 9.0)
	if near != _was_near:
		_was_near = near
		if near:
			wake()
		else:
			set_process(false)
			for speaker: Node in find_children("*", "AudioStreamPlayer3D", false, false):
				if speaker != _gas:
					(speaker as AudioStreamPlayer3D).stop()
			if biscuits <= 0 or baked > 1.7:
				biscuits = 6
				baked = 0.0
				_show_biscuits()
			for pan: LullKitchenPan in pans:
				pan.left_alone()
	if near:
		_refresh()


func _refresh() -> void:
	var held := Hands.carried(self)
	for pan: LullKitchenPan in pans:
		pan.refresh(held)
	_door_handle.prompt = "Close the oven" if oven_open else "Open the oven"
	_tray_handle.enabled = oven_open and biscuits > 0
	_tray_handle.prompt = "Take a biscuit" if baked > 0.5 else "Look at the biscuits"


func _add_oven() -> void:
	_door = pivot(Vector3(-0.42, 0.2, 0.352))
	part(PenthouseLarder.cached("lull_oven_door", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.86, 0.56, 0.034), 0.012, "#e9e0c8 r0.16"), Vector3(0, 0.28, 0.017)],
		[PenthouseLarder.slab(Vector3(0.7, 0.34, 0.012), 0.005, "#e9e0c8 r0.16"), Vector3(0, 0.22, 0.037)],
		[PenthouseLarder.slab(Vector3(0.62, 0.016, 0.016), 0.007, LullKitchenFood.NICKEL), Vector3(0, 0.495, 0.08)],
		[PenthouseLarder.slab(Vector3(0.022, 0.022, 0.06), 0.006, LullKitchenFood.NICKEL), Vector3(-0.27, 0.495, 0.054)], [PenthouseLarder.slab(Vector3(0.022, 0.022, 0.06), 0.006, LullKitchenFood.NICKEL), Vector3(0.27, 0.495, 0.054)],
		[PenthouseLarder.disc(0.045, 0.01, LullKitchenFood.NICKEL), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0.25, 0.046))],
		[PenthouseLarder.disc(0.038, 0.011, "#f2ead6 r0.3"), PenthouseLarder.tilted(Vector3(PI / 2.0, 0, 0), Vector3(0, 0.25, 0.047))],
		[Blocks.box_mesh(Vector3(0.003, 0.03, 0.002), "#b02a20 r0.4"), PenthouseLarder.tilted(Vector3(0, 0, -0.7), Vector3(0.008, 0.259, 0.0535))]])), Vector3.ZERO, _door)
	words("COLD   SLOW   QUICK", 0.0075, Vector3(0, 0.234, 0.0532), Color("2a2622"), "deco", _door)
	_door_handle = handle("", Vector3(0.86, 0.56, 0.1), Vector3(0, 0.28, 0.05), func(_player: Player) -> void:
		oven_open = not oven_open
		if oven_open:
			_tray.show()
		sound("door_open" if oven_open else "door_close", Vector3(-0.42, 0.4, 0.3), -12.0, 0.75)
		var move := create_tween().set_trans(Tween.TRANS_SINE)
		move.tween_property(_door, "rotation:x", 1.45 if oven_open else 0.0, 0.5)
		move.parallel().tween_property(_tray, "position:z", TRAY_OUT if oven_open else TRAY_IN, 0.5)
		move.tween_callback(func() -> void: _tray.visible = oven_open)
		_refresh(), _door)
	_oven_fire = tube([Vector3(-0.78, 0.235, 0.1), Vector3(-0.06, 0.235, 0.1), Vector3(-0.06, 0.235, -0.1), Vector3(-0.78, 0.235, -0.1)], 0.008, "#5a7cff r1 g1.8")
	_tray = pivot(Vector3(-0.42, 0.42, TRAY_IN))
	_tray.hide()
	part(PenthouseLarder.cached("lull_oven_tray", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.slab(Vector3(0.6, 0.006, 0.36), 0.002, "#3c3a3a r0.5 m0.6"), Vector3.ZERO], [PenthouseLarder.slab(Vector3(0.6, 0.022, 0.008), 0.003, "#3c3a3a r0.5 m0.6"), Vector3(0, 0.008, 0.18)]])), Vector3.ZERO, _tray)
	_tray_handle = handle("", Vector3(0.58, 0.1, 0.34), Vector3(0, 0.04, 0), func(player: Player) -> void:
		if baked < 0.5:
			Captions.say(self, "There are six biscuits here, ready to bake." if not oven_lit else "The biscuits are still baking. They bake faster with the door shut.")
			return
		if LullKitchenFood.serve(player, {"id": "biscuit", "done": baked}):
			biscuits -= 1
			_show_biscuits(), _tray)


func _show_biscuits() -> void:
	var key := biscuits * 100 + roundi(baked * 10.0)
	if key == _shown:
		return
	_shown = key
	for old: Node in _tray.get_children():
		if old.has_meta(&"biscuit"):
			old.queue_free()
	for i: int in biscuits:
		var one := LullKitchenFood.biscuit(_tray, baked, Vector3((i % 3 - 1) * 0.17, 0.004, (i / 3 - 0.5) * 0.16))
		one.scale = Vector3(1.05, 0.55 + 0.5 * clampf(baked * 1.5, 0.0, 1.0), 1.05)
		one.set_meta(&"biscuit", true)
		Blocks.light_from_probes(one)


func capture() -> Variant:
	var kept: Array = []
	for pan: LullKitchenPan in pans:
		kept.append({"heat": pan.heat, "state": pan.state()})
	return {"lit": lit.duplicate(), "pans": kept, "oven": oven_lit, "open": oven_open, "baked": baked, "biscuits": biscuits}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	for i: int in 6:
		lit[i] = bool(was.lit[i])
		pans[i].heat = float(was.pans[i].heat)
		pans[i].set_state(was.pans[i].state as Dictionary)
	oven_lit = bool(was.oven)
	oven_open = bool(was.open)
	baked = float(was.baked)
	biscuits = int(was.biscuits)
	_door.rotation.x = 1.45 if oven_open else 0.0
	_tray.position.z = TRAY_OUT if oven_open else TRAY_IN
	_tray.visible = oven_open
	_show()
