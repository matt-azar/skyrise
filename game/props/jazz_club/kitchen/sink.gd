class_name LullKitchenSink
extends Prop
## Two deep basins under the window: suds in one, a tap for rinsing over the other, a pile
## that never quite goes down, and a rack.

const RIM := 0.9
const SUDS := Vector3(-0.32, 0.8, 0.06)
const RINSE := Vector3(0.32, 0.72, 0.06)
const RACK := Vector3(0.95, RIM, 0.0)
const PILE := Vector3(-0.95, RIM, 0.02)

var running: Array[bool] = [false, false]
var pile := 6
var racked := 2
## The plate in the suds, by how much is still on it from 1 to 0, or -1.
var grime := -1.0

var _streams: Array[MeshInstance3D] = []
var _crosses: Array[Node3D] = []
var _tap_handles: Array[Interactable] = []
var _hiss: AudioStreamPlayer3D
var _suds_handle: Interactable
var _pile_node: Node3D
var _pile_handle: Interactable
var _rack_node: Node3D
var _rack_handle: Interactable
var _washing: Node3D
var _brush: Node3D
var _foam: MeshInstance3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 2:
		_add_tap(i, Vector3([SUDS.x, RINSE.x][i], 0, 0))
	_hiss = loop("loop_water_tap", Vector3(0, 1.1, 0), -13.0, 11.0)
	part(PenthouseLarder.cached("lull_suds_water", func() -> Mesh: return Blocks.box_mesh(Vector3(0.52, 0.004, 0.4), "#c8dcd8 r0.05 a0.7")), SUDS)
	_foam = part(PenthouseLarder.cached("lull_foam", func() -> Mesh:
		var parts: Array = []
		for i: int in 60:
			var at := Vector3((fmod(i * 0.618, 1.0) - 0.5) * 0.47, 0.004 + 0.006 * absf(sin(i * 2.7)), (fmod(i * 0.414, 1.0) - 0.5) * 0.36)
			if at.length() > 0.09:
				parts.append([PenthouseLarder.orb(Vector3.ONE * (0.022 + 0.022 * absf(sin(i * 4.1))), "#fbfdfa r0.2", 7), at])
		return PenthouseLarder.gather(parts)), SUDS)
	_washing = pivot(SUDS + Vector3(0, 0.02, 0.02))
	_washing.rotation = Vector3(0.35, 0, 0)
	_brush = pivot(SUDS + Vector3(0.2, 0.13, 0.12))
	part(PenthouseLarder.cached("lull_brush", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(0, 0.018, 0), Vector3(0.09, 0.03, 0), Vector3(0.18, 0.05, 0)], 0.007, LullKitchenFood.WOOD, 8), Vector3.ZERO], [PenthouseLarder.disc(0.028, 0.012, LullKitchenFood.WOOD), Vector3(-0.015, 0.018, 0)], [PenthouseLarder.disc(0.026, 0.024, "#e8dcb8 r1"), Vector3(-0.015, 0.002, 0)]])), Vector3.ZERO, _brush)
	_suds_handle = handle("", Vector3(0.54, 0.16, 0.42), SUDS + Vector3.UP * 0.07, _scrub)
	_pile_node = pivot(PILE)
	_pile_handle = handle("", Vector3(0.36, 0.3, 0.36), PILE + Vector3.UP * 0.15, _use_pile)
	_rack_node = pivot(RACK)
	part(PenthouseLarder.cached("lull_dish_rack", func() -> Mesh:
		var parts: Array = [[PenthouseLarder.bent([Vector3(-0.2, 0.02, -0.17), Vector3(0.2, 0.02, -0.17), Vector3(0.2, 0.02, 0.17), Vector3(-0.2, 0.02, 0.17), Vector3(-0.2, 0.02, -0.17)], 0.005, "#c98a5c r0.6", 6), Vector3.ZERO]]
		for i: int in 9:
			parts.append([PenthouseLarder.bent([Vector3(-0.18 + i * 0.045, 0.02, -0.1), Vector3(-0.18 + i * 0.045, 0.11, -0.03), Vector3(-0.18 + i * 0.045, 0.02, 0.04)], 0.0035, "#c98a5c r0.6", 5), Vector3.ZERO])
		return PenthouseLarder.gather(parts)), RACK)
	_rack_handle = handle("", Vector3(0.44, 0.28, 0.36), RACK + Vector3.UP * 0.14, _use_rack)
	Blocks.light_from_probes(self)
	var clock := Timer.new()
	clock.wait_time = 0.15
	clock.autostart = true
	clock.timeout.connect(func() -> void:
		if HotelFood.is_near(self, 4.0):
			_refresh())
	add_child(clock)
	_show()


func _add_tap(which: int, at: Vector3) -> void:
	var spout := at + Vector3(0, 1.14, 0.0)
	part(PenthouseLarder.cached("lull_sink_tap", func() -> Mesh: return PenthouseLarder.gather([
		[PenthouseLarder.bent([Vector3(-0.1, 1.02, -0.24), Vector3(-0.1, 1.02, -0.19), Vector3(0.1, 1.02, -0.19), Vector3(0.1, 1.02, -0.24)], 0.013, LullKitchenFood.NICKEL, 10), Vector3.ZERO],
		[PenthouseLarder.bent([Vector3(0, 1.02, -0.19), Vector3(0, 1.18, -0.18), Vector3(0, 1.22, -0.13), Vector3(0, 1.215, -0.04), Vector3(0, 1.19, -0.005), Vector3(0, 1.14, 0)], 0.0115, LullKitchenFood.NICKEL, 10), Vector3.ZERO]])), at)
	var cross := pivot(at)
	for side: float in [-1.0, 1.0]:
		var valve := pivot(Vector3(side * 0.1, 1.05, -0.19), cross)
		part(PenthouseLarder.cached("lull_valve", func() -> Mesh: return PenthouseLarder.gather([[PenthouseLarder.disc(0.013, 0.03, LullKitchenFood.NICKEL), Vector3.ZERO], [PenthouseLarder.slab(Vector3(0.07, 0.012, 0.013), 0.005, LullKitchenFood.NICKEL), Vector3(0, 0.018, 0)], [PenthouseLarder.slab(Vector3(0.013, 0.012, 0.07), 0.005, LullKitchenFood.NICKEL), Vector3(0, 0.018, 0)], [PenthouseLarder.disc(0.0105, 0.011, "#efe8d6 r0.2"), Vector3(0, 0.023, 0)]])), Vector3.ZERO, valve)
	_crosses.append(cross)
	var low: float = [SUDS.y, RINSE.y - 0.06][which]
	var stream := part(PenthouseLarder.cached("lull_stream%d" % which, func() -> Mesh: return PenthouseLarder.disc(0.0065, spout.y - low, "#d8ecf4 r0.05 a0.5")), Vector3(at.x, (spout.y + low) / 2.0, 0))
	stream.hide()
	_streams.append(stream)
	_tap_handles.append(handle("", Vector3(0.32, 0.26, 0.24), at + Vector3(0, 1.12, -0.12), _use_tap.bind(which)))


func _use_tap(player: Player, which: int) -> void:
	var hands := Hands.of(player)
	var held := hands.item
	if _busy:
		return
	if held != null and held.id == &"lull_coffee_pot":
		held.data["water"] = 1.0
		Captions.say(self, "Full to the mark.")
	elif held is LullKitchenPlate and (held as LullKitchenPlate).is_dirty():
		Captions.say(self, "Suds first. Mrs. Tibbs would know.")
		return
	elif held != null and held.data.has("holds"):
		if held.data.get("dirty", false):
			held.data.erase("dirty")
			Captions.say(self, "Rinsed.")
		else:
			PenthouseLarder.pour(held, "water")
	elif held != null and held.data.has("water"):
		held.data["water"] = 1.0
		held.data["filled"] = true
	else:
		_run(which, not running[which])
		return
	hands.describe()
	_busy = true
	var was := running[which]
	_run(which, true)
	await get_tree().create_timer(1.3, false).timeout
	if is_inside_tree():
		_busy = false
		_run(which, was)


func _run(which: int, now: bool) -> void:
	running[which] = now
	_streams[which].visible = now
	for valve: Node in _crosses[which].get_children():
		create_tween().tween_property(valve, "rotation:y", 1.3 if now else 0.0, 0.2)
	if running.has(true) != _hiss.playing:
		if running.has(true):
			_hiss.play()
		else:
			_hiss.stop()
	_refresh()


func _use_pile(player: Player) -> void:
	var held := Hands.of(player).item as LullKitchenPlate
	if held != null and held.is_dirty():
		Hands.of(player).discard()
		pile += 1
	elif grime >= 0.0:
		Captions.say(self, "There’s one in the suds. Scrub that first.")
		return
	elif pile <= 0:
		Captions.say(self, "All done. Nobody will believe it.")
		return
	else:
		pile -= 1
		grime = 1.0
	sound("jazz_kitchen_plate", PILE, -10.0, 0.9)
	_show()


func _scrub(player: Player) -> void:
	var held := Hands.of(player).item as LullKitchenPlate
	if grime < 0.0 and held != null and held.is_dirty():
		Hands.of(player).discard()
		grime = 1.0
		sound("hotel_splash", SUDS, -20.0, 1.2)
	elif grime < 0.0:
		Captions.say(self, "Hot suds, up to the wrist. There’s always a plate to do.")
		return
	elif not _busy:
		_busy = true
		sound("jazz_kitchen_scrub", SUDS, -9.0, randf_range(0.95, 1.05))
		var round_ := create_tween()
		for i: int in 6:
			round_.tween_property(_brush, "position", SUDS + Vector3(cos(i * 1.6) * 0.06, 0.055, sin(i * 1.6) * 0.05 + 0.01), 0.11)
		round_.tween_property(_brush, "position", SUDS + Vector3(0.2, 0.13, 0.12), 0.2)
		await round_.finished
		if not is_inside_tree():
			return
		_busy = false
		grime = snappedf(grime - 0.34, 0.01)
		if grime <= 0.0:
			grime = -1.0
			racked = mini(racked + 1, 8)
			sound("jazz_kitchen_plate", RACK, -10.0, 1.15)
			Captions.say(self, "Clean. You could read the time in it." if racked < 8 else "The rack is full. Somebody owes you a beer.")
	_show()


func _use_rack(player: Player) -> void:
	var held := Hands.of(player).item as LullKitchenPlate
	if held != null and held.is_bare():
		Hands.of(player).discard()
		racked = mini(racked + 1, 8)
	elif held == null and racked > 0:
		racked -= 1
		Hands.of(player).take(LullKitchenPlate.new())
	else:
		Captions.say(self, "The rack is for clean plates." if held != null else "Empty, and dripping.")
		return
	sound("jazz_kitchen_plate", RACK, -12.0, 1.1)
	_show()


func _refresh() -> void:
	var held := Hands.carried(self)
	var dirty := held is LullKitchenPlate and (held as LullKitchenPlate).is_dirty()
	for i: int in 2:
		_tap_handles[i].prompt = "Turn off the tap" if running[i] else "Turn on the tap"
		if held != null and held.id == &"lull_coffee_pot":
			_tap_handles[i].prompt = "Fill the pot"
		elif held != null and held.data.has("holds"):
			_tap_handles[i].prompt = "Rinse the cup" if held.data.get("dirty", false) else "Fill the cup"
	_suds_handle.prompt = "Scrub" if grime >= 0.0 else "Wash the plate" if dirty else "Feel the water"
	_pile_handle.prompt = "Leave it on the pile" if dirty else "Take one to wash"
	_rack_handle.prompt = "Put it in the rack" if held is LullKitchenPlate else "Take a clean plate"


func _show() -> void:
	for holder: Node3D in [_pile_node, _rack_node, _washing]:
		for old: Node in holder.get_children():
			old.queue_free()
	for i: int in pile:
		var plate := PenthouseLarder.show_mesh(LullKitchenFood.plate_mesh(), Vector3(0.012 * sin(i * 2.4), i * 0.019, 0.012 * cos(i * 1.9)), _pile_node)
		plate.rotation = Vector3(0.05 * sin(i * 1.7), i, 0.05 * cos(i * 2.3))
		LullKitchenFood.lump(plate, "smear", [[Vector3.ZERO, Vector3(0.09, 0.0015, 0.05)], [Vector3(0.03, 0, 0.03), Vector3(0.04, 0.0015, 0.05)]], Vector3(-0.01, 0.0085, 0), Color(["a8611c", "e0a030", "6a3018"][i % 3]), 0.3)
	for i: int in racked:
		var plate := PenthouseLarder.show_mesh(LullKitchenFood.plate_mesh(), Vector3(-0.155 + i * 0.045, 0.145, -0.03), _rack_node)
		plate.rotation.z = PI / 2.0 - 0.13
	if grime >= 0.0:
		PenthouseLarder.show_mesh(LullKitchenFood.plate_mesh(), Vector3.ZERO, _washing)
		var smear := LullKitchenFood.lump(_washing, "smear", [[Vector3.ZERO, Vector3(0.09, 0.0015, 0.05)], [Vector3(0.03, 0, 0.03), Vector3(0.04, 0.0015, 0.05)]], Vector3(-0.01, 0.0085, 0), Color("a8611c"), 0.2)
		smear.scale = Vector3.ONE * (0.35 + 0.75 * grime)
	_foam.visible = true
	Blocks.light_from_probes(self)
	_refresh()


func capture() -> Variant:
	return {"pile": pile, "racked": racked, "grime": grime, "running": running.duplicate()}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	pile = int(was.get("pile", 6))
	racked = int(was.get("racked", 2))
	grime = float(was.get("grime", -1.0))
	for i: int in 2:
		_run(i, bool((was.get("running", [false, false]) as Array)[i]))
	_show()
