extends PenthouseKitchenProp
## A deep sink under the window. It fills what is held under the tap, washes
## what is dirty, and holds water when the plug is in.

const SPOUT := Vector3(0, 1.17, -0.02)
const BASIN := 0.74

var running := false
var plugged := false
var water := 0.0

var _stream: MeshInstance3D
var _hiss: AudioStreamPlayer3D
var _handle: Interactable
var _pool: MeshInstance3D
var _plug: Node3D
var _plug_handle: Interactable
var _cross: Node3D
var _busy := false


func _ready() -> void:
	remember()
	show_mesh(PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(-0.11, 0.92, -0.2), Vector3(-0.11, 1.0, -0.2), Vector3(0.11, 1.0, -0.2), Vector3(0.11, 0.92, -0.2)], 0.012, "pent_brass", 12), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0, 1.0, -0.2), Vector3(0, 1.2, -0.2), Vector3(0, 1.27, -0.175), Vector3(0, 1.3, -0.12), Vector3(0, 1.28, -0.06), Vector3(0, 1.23, -0.025), Vector3(0, 1.17, -0.02)], 0.011, "pent_brass", 12), Vector3.ZERO],
		[PenthouseLarder.disc(0.02, 0.02, "pent_brass"), Vector3(0, 1.02, -0.2)], [PenthouseLarder.disc(0.015, 0.02, "pent_brass"), Vector3(0, 1.175, -0.02)]]))
	_cross = pivot(Vector3(0, 0, 0))
	for side: float in [-1.0, 1.0]:
		var valve := pivot(Vector3(side * 0.11, 1.035, -0.2), _cross)
		show_mesh(PenthouseLarder.cached("valve", func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.disc(0.013, 0.03, "pent_brass"), Vector3.ZERO],
			[PenthouseLarder.slab(Vector3(0.075, 0.012, 0.012), 0.005, "pent_brass"), Vector3(0, 0.018, 0)], [PenthouseLarder.slab(Vector3(0.012, 0.012, 0.075), 0.005, "pent_brass"), Vector3(0, 0.018, 0)],
			[PenthouseLarder.disc(0.01, 0.01, "#efe6cf r0.2"), Vector3(0, 0.024, 0)]])), Vector3.ZERO, valve)
	_stream = show_mesh(PenthouseLarder.cached("stream", func() -> Mesh: return PenthouseLarder.disc(0.006, 1.0, "#d8ecf4 r0.05 a0.5")))
	_stream.hide()
	_pool = show_mesh(PenthouseLarder.cached("pool", func() -> Mesh: return Blocks.box_mesh(Vector3(0.6, 0.004, 0.4), "#a8c4c4 r0.03 a0.45")), Vector3(0, BASIN, 0.03))
	_hiss = loop("loop_water_tap", SPOUT, -12.0, 12.0)
	_handle = handle("Turn on the tap", Vector3(0.36, 0.38, 0.3), Vector3(0, 1.13, -0.11), _use)
	_plug = pivot(Vector3(0.2, 0.925, -0.21))
	show_mesh(PenthouseLarder.gather([[PenthouseLarder.disc(0.024, 0.016, "#2a2a28 r0.7"), Vector3(0, 0.008, 0)],
		[PenthouseLarder.bent([Vector3(0, 0.016, 0), Vector3(0, 0.03, 0), Vector3(0.012, 0.036, 0)], 0.003, "pent_brass", 6), Vector3.ZERO]]), Vector3.ZERO, _plug)
	_plug_handle = handle("Put the plug in", Vector3(0.09, 0.08, 0.09), Vector3(0, 0.02, 0), func(_player: Player) -> void:
		plugged = not plugged
		sound("click", _plug.position, -10.0, 0.6)
		if not plugged and water > 0.05:
			sound("slurp", Vector3(0, BASIN, 0), -6.0, 0.5)
		_show(), _plug)
	set_process(false)
	_show()
	keep_fresh()


func capture() -> Variant:
	return {"plugged": plugged, "water": water}


func restore(state: Variant) -> void:
	plugged = bool(state.plugged)
	water = float(state.water)
	_show()


func _refresh() -> void:
	var held := Hands.carried(self)
	if held != null and held.data.get("dirty", false):
		_handle.prompt = "Wash the " + ("plate" if held.id == &"plate" else String(held.data.holds))
	elif held != null and held.id == &"kettle":
		_handle.prompt = "Fill the kettle"
	elif PenthouseLarder.can_fill(held):
		_handle.prompt = "Fill the " + String(held.data.holds)
	else:
		_handle.prompt = "Turn off the tap" if running else "Turn on the tap"


func _use(player: Player) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if _busy:
		return
	if held != null and held.data.get("dirty", false):
		held.data.erase("dirty")
		Captions.say(self, "Clean.")
		if held.id == &"plate":
			held.title = "Clean plate"
		sound("penthouse_kitchen_china", SPOUT, -12.0)
	elif held != null and held.id == &"kettle":
		held.data["water"] = 1.0
		held.data["heat"] = float(held.data.heat) * 0.2
		Captions.say(self, "Full.")
	elif PenthouseLarder.can_fill(held):
		PenthouseLarder.pour(held, "water")
	else:
		_run(not running)
		return
	hands.describe()
	_busy = true
	var was := running
	_run(true)
	await pause(1.4)
	if not is_inside_tree():
		return
	_busy = false
	_run(was)


func _run(now: bool) -> void:
	running = now
	create_tween().tween_property(_cross.get_child(0), "rotation:y", 1.2 if now else 0.0, 0.2)
	if now:
		_hiss.play()
	else:
		_hiss.stop()
	_show()


func _show() -> void:
	_plug.position = Vector3(0.0, BASIN - 0.012, 0.03) if plugged else Vector3(0.2, 0.925, -0.21)
	_plug_handle.prompt = "Pull the plug" if plugged else "Put the plug in"
	_pool.visible = water > 0.02
	_pool.position.y = BASIN + 0.004 + water * 0.12
	var floor_at := _pool.position.y if _pool.visible else BASIN
	_stream.visible = running
	_stream.position = Vector3(SPOUT.x, (SPOUT.y + floor_at) / 2.0, SPOUT.z)
	_stream.scale.y = SPOUT.y - floor_at
	set_process(running or (water > 0.0 and not plugged))
	_refresh()


func _process(delta: float) -> void:
	if running and plugged:
		water = minf(water + delta * 0.08, 1.0) # The rest goes down the overflow.
	elif not plugged:
		water = maxf(water - delta * 0.25, 0.0)
	_show()
