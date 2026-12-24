class_name HospitalSurgeryPemberton
extends Prop
## Mr. Pemberton, the practice patient: varnished maple, canvas and brass, built for
## teaching steady hands. Behind his doors are six operations (`HospitalSurgeryOp`).
## Each one leaves him easier: his breathing evens out, his mustache lifts, and his bow
## tie straightens a little. His still parts come from tools/floors/hospital_surgery.py.

const ORDER: Array[String] = ["throat", "heart", "lungs", "stomach", "knee", "close"]
## Where each door is: its middle, how far the eyes are above it, and its space.
const DOORS: Dictionary[String, Dictionary] = {
	"throat": {"at": Vector3(0, 1.02, -0.495), "size": Vector2(0.11, 0.1), "top": 1.098, "far": 0.27, "prompt": "Operate: a frog in the throat", "again": "Look down his throat again", "hint": "Mouse: move the forceps     Click: close and open them     [Esc]  Step back"},
	"heart": {"at": Vector3(0.0875, 1.0, -0.28), "size": Vector2(0.155, 0.16), "top": 1.124, "far": 0.36, "prompt": "Operate: an uneven heart", "again": "Work on his heart again", "hint": "Hold a wheel with a click and take it to the empty post     [Esc]  Step back"},
	"lungs": {"at": Vector3(-0.0875, 1.0, -0.28), "size": Vector2(0.155, 0.16), "top": 1.124, "far": 0.36, "prompt": "Operate: short of breath", "again": "Breathe with him again", "hint": "Hold a click or Space as the lamp rises     Let go as it falls     [Esc]  Step back"},
	"stomach": {"at": Vector3(0, 1.0, -0.1), "size": Vector2(0.33, 0.16), "top": 1.124, "far": 0.37, "prompt": "Operate: butterflies in the stomach", "again": "Look in his stomach again", "hint": "Mouse: move the forceps     Click: close and open them     [Esc]  Step back"},
	"knee": {"at": Vector3(0.11, 0.97, 0.58), "size": Vector2(0.13, 0.12), "top": 1.062, "far": 0.29, "prompt": "Operate: a rattle in the knee", "again": "Look in his knee again", "hint": "Mouse: move the forceps     Click: close and open them     [Esc]  Step back"},
	"close": {"at": Vector3(0, 1.122, 0.1), "size": Vector2(0.2, 0.09), "top": 1.122, "far": 0.27, "prompt": "Close with four stitches", "again": "Stitch him again", "hint": "Hold a click at a mark below the seam, cross it, and let go above     [Esc]  Step back"},
}
const OPEN := 2.05

## Operation id to the words it ended with.
var done: Dictionary = {}
var active := ""
var key_taken := false

var _ops: Dictionary[String, HospitalSurgeryOp] = {}
var _stations: Dictionary[String, PropStation] = {}
var _lids: Dictionary[String, Array] = {}
var _chest: Node3D
var _head: Node3D
var _tie: Node3D
var _mustache: Array[Node3D] = []
var _brows: Array[Node3D] = []
var _lid_right: Node3D
var _dish: Dictionary[String, Node3D] = {}
var _bell: Node3D
var _breathing: AudioStreamPlayer3D
var _phase := 0.0
var _ease := 0.0 ## 0 uneasy, 1 comfortable
var _wait := 6.0
var _told: Array[String] = []
var _was_done := false


func _ready() -> void:
	_chest = pivot(Vector3.ZERO)
	_make_head()
	for id: String in ORDER:
		_make_door(id)
	_make_dish()
	_bell = pivot(Vector3(0.262, 1.02, -0.43))
	HospitalSurgery.bar(_bell, [Vector3.ZERO, Vector3(0, 0.05, 0), Vector3(0.012, 0.062, 0)], 0.002, HospitalSurgery.BRASS)
	lathe([Vector2(0.0, 0.0), Vector2(0.017, 0.0), Vector2(0.0145, 0.006), Vector2(0.009, 0.016), Vector2(0.0, 0.021)], Vector3(0.014, 0.043, 0), HospitalSurgery.BRASS, _bell)
	_breathing = loop("loop_hospital_surgery_breath", Vector3(0, 1.15, -0.5), -20.0, 7.0)
	handle("Give him everything back", Vector3(0.09, 0.09, 0.12), Vector3(0.23, 1.0, 0.2), func(_player: Player) -> void: _again())
	var crank := pivot(Vector3(0.2, 1.0, 0.2))
	HospitalSurgery.bar(crank, [Vector3.ZERO, Vector3(0.024, 0, 0)], 0.003, HospitalSurgery.BRASS)
	HospitalSurgery.cut(crank, [Vector2(-0.018, -0.008), Vector2(0.018, -0.008), Vector2(0.022, 0.0), Vector2(0.018, 0.008), Vector2(-0.018, 0.008), Vector2(-0.022, 0.0)], 0.003, HospitalSurgery.BRASS, Vector3(0.026, 0, 0), Vector3(0, PI / 2, 0))
	remember()
	Hospital.listen_to(self, "loop_hospital_surgery_breath", "Clockwork, bellows, and somebody humming who isn't there.")
	_show()


func capture() -> Variant:
	return {"done": done, "key": key_taken, "stitches": (_ops["close"] as HospitalSurgeryOpStitch).capture_stitches()}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	done = (saved.get("done", {}) as Dictionary).duplicate(true)
	key_taken = bool(saved.get("key", false))
	_was_done = is_well()
	for id: String in ORDER:
		_remake(id)
	(_ops["close"] as HospitalSurgeryOpStitch).restore_stitches(saved.get("stitches", []) if done.has("close") else [])
	_show()


## True once all six operations are done.
func is_well() -> bool:
	return done.size() == ORDER.size()


func op(id: String) -> HospitalSurgeryOp:
	return _ops[id]


## Called by an operation when the brass rim is touched.
func ring_bell() -> void:
	sound("hospital_surgery_bell", _bell.position, -10.0, randf_range(0.98, 1.03))
	var shake := create_tween()
	for i: int in 5:
		shake.tween_property(_bell, "rotation:x", 0.3 / (i + 1) * (1.0 if i % 2 else -1.0), 0.05)
	shake.tween_property(_bell, "rotation:x", 0.0, 0.05)


## Called by an operation when something has been lifted out.
func to_dish(id: String) -> void:
	match id:
		"butterfly":
			var butterfly := HospitalSurgery.other(self, "Butterfly") as HospitalSurgeryButterfly
			if butterfly != null:
				butterfly.appear()
			sound("hospital_surgery_flutter", Vector3(0.5, 1.1, 0.7), -12.0)
		"moth":
			HospitalSurgery.keep(self, "moth", true)
			sound("hospital_surgery_flutter", Vector3(0.2, 1.3, 0.5), -10.0)
			_show_moth()
			Captions.say(self, "The moth goes straight up to the lamp.")
		_:
			if id == "key":
				key_taken = false
			_dish[id].set_meta(&"in", true)
			sound("hospital_surgery_dish_%d" % (randi() % 3), Vector3(0.5, 1.05, 0.8), -8.0)
	_show_dish()


## Starts the operation behind a door at a chosen moment, for pictures.
func pose_for_picture(id: String, moment: float) -> void:
	var work := _ops[id]
	var lift := work as HospitalSurgeryOpLift
	if lift != null:
		if lift is HospitalSurgeryOpStomach and moment > 1.0:
			var bag := lift as HospitalSurgeryOpStomach
			bag.out.assign(["spoon", "butterfly"])
			bag.tying = true
			bag.threaded = 6 if moment < 2.0 else 8
			bag.closed = 0.0 if moment < 2.0 else moment - 2.0
			bag.hand = Vector2(0.02, 0.03)
			return
		lift.hand = lift.middle(moment)
		lift._along = moment
	elif work is HospitalSurgeryOpHeart:
		(work as HospitalSurgeryOpHeart)._fit()
	elif work is HospitalSurgeryOpLungs:
		(work as HospitalSurgeryOpLungs).breath = moment
	elif work is HospitalSurgeryOpStitch:
		var seam := work as HospitalSurgeryOpStitch
		for i: int in 2:
			seam.stitches.append(seam._even(i))
		seam.hand = Vector2(0.018, -0.011)
		seam._draw()


func _process(delta: float) -> void:
	var away := HospitalSurgery.distance(self)
	if away > 9.0:
		if _breathing.playing:
			_breathing.stop()
		return
	if not _breathing.playing:
		_breathing.play(randf() * 3.0)
	_ease = move_toward(_ease, float(done.size()) / ORDER.size(), delta * 0.15)
	_phase += delta / lerpf(3.6, 5.6, _ease)
	var breath := 0.5 - cos(_phase * TAU) * 0.5
	if not done.has("lungs"): # It catches halfway.
		breath = clampf(breath + sin(_phase * TAU * 3.0) * 0.16, 0.0, 1.0)
	_breathing.pitch_scale = lerpf(1.35, 0.9, _ease)
	_chest.position.y = breath * 0.0035
	_tie.rotation.y = lerpf(-0.62, 0.0, _ease)
	_tie.position.y = 1.139 + breath * 0.003
	_head.position.y = 1.045 + breath * 0.0015
	for side: int in 2:
		var way := -1.0 if side == 0 else 1.0
		_mustache[side].rotation.z = way * lerpf(-0.42, 0.2, _ease)
		_brows[side].rotation.z = way * lerpf(-0.34, 0.06, _ease)
	if not active.is_empty():
		_ops[active].steady = _steadiness()
		_ops[active].step(delta, _stations[active].stick())
		return
	_wait -= delta
	if _wait < 0.0 and away < 6.0:
		_wait = randf_range(9.0, 19.0)
		_murmur()


## The noises of somebody not quite well.
func _murmur() -> void:
	if is_well():
		return
	var at := Vector3(0, 1.1, -0.5)
	if not done.has("throat") and randf() < 0.6:
		sound("hospital_surgery_croak", at, -14.0)
	elif not done.has("lungs"):
		sound("hospital_surgery_cough", at, -16.0)
	elif not done.has("knee"):
		sound("hospital_surgery_gear_slip", Vector3(0.1, 1, 0.6), -22.0, 1.4)


## Washed hands and the lamp over him both help.
func _steadiness() -> float:
	var much := 0.25
	var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
	if lamp != null and lamp.is_over(global_position):
		much += 0.45
	if bool(HospitalSurgery.recall(self, "scrubbed", false)):
		much += 0.3
	return much


func _begin(id: String) -> void:
	active = id
	done.erase(id)
	_was_done = false
	if id == "stomach":
		var butterfly := HospitalSurgery.other(self, "Butterfly") as HospitalSurgeryButterfly
		if butterfly != null:
			butterfly.hide_away()
	elif id == "knee":
		HospitalSurgery.keep(self, "moth", false)
		_show_moth()
	for item: String in _belongs(id):
		_dish[item].set_meta(&"in", false)
	_show()
	_swing(id, true)
	_ops[id].start()
	_ops[id].steady = _steadiness()
	if id not in _told:
		_told.append(id)
		HospitalSurgeryScreen.speak(self, id)
	var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
	if lamp != null and not lamp.is_over(global_position):
		Captions.say(self, "It would be easier with the great lamp over him.")


func _end(id: String) -> void:
	active = ""
	_ops[id].stop()
	_swing(id, false)
	_show()


func _done(id: String) -> void:
	var words_now := _ops[id].words_when_done()
	done[id] = words_now
	_stations[id].say_hint(words_now)
	sound("hospital_surgery_purr", DOORS[id].at, -14.0)
	_show()
	var all := is_well() and not _was_done
	if all:
		_was_done = true
	else:
		HospitalSurgeryScreen.speak(self, "done_%d" % (1 + done.size() % 4))
	await get_tree().create_timer(2.6, false).timeout
	if not is_inside_tree():
		return
	if _stations[id].in_use() and done.has(id):
		_stations[id].leave()
	if all:
		_well()


## Everything is done: a waltz from somewhere in his chest, and a wink when nobody looks.
func _well() -> void:
	sound("hospital_surgery_waltz", Vector3(0, 1.1, -0.2), -6.0)
	HospitalSurgeryScreen.speak(self, "finished")
	var hospital := Hospital.of(self)
	if hospital != null:
		hospital.remark("Operated on Mr. Pemberton. He is sleeping well.")
		hospital.tell(&"operated")
		hospital.when_unseen(self, Vector3(0, 1.1, -0.66), func() -> void: _wink(true))
	fact("hospital_operation")


func _wink(now: bool) -> void:
	_lid_right.rotation.x = -1.2 if now and is_well() else 0.0


## Wound back to the start, with everything where it was.
func _again() -> void:
	if not active.is_empty():
		return
	sound("hospital_surgery_crank", Vector3(0.23, 1, 0.2), -10.0)
	done.clear()
	key_taken = false
	_was_done = false
	HospitalSurgery.keep(self, "moth", false)
	_show_moth()
	for item: String in _dish:
		_dish[item].set_meta(&"in", false)
	var butterfly := HospitalSurgery.other(self, "Butterfly") as HospitalSurgeryButterfly
	if butterfly != null:
		butterfly.hide_away()
	for id: String in ORDER:
		_remake(id)
	Captions.say(self, "He swallows it all again. He is used to it.")
	_show()


func _show() -> void:
	for id: String in ORDER:
		_stations[id].prompt = DOORS[id].again if done.has(id) else DOORS[id].prompt
	for item: String in _dish:
		if done.has(_owner_of(item)):
			_dish[item].set_meta(&"in", true)
	_wink(is_well() and _lid_right.rotation.x < -0.5)
	_show_dish()


func _show_moth() -> void:
	var lamp := HospitalSurgery.other(self, "Lamp") as HospitalSurgeryLamp
	if lamp != null:
		lamp.show_moth()


func _show_dish() -> void:
	for item: String in _dish:
		var here := bool(_dish[item].get_meta(&"in", false)) and not (item == "key" and key_taken)
		_dish[item].visible = here
		for thing: Node in _dish[item].find_children("*", "Interactable", true, false):
			(thing as Interactable).enabled = here
			(thing as Interactable).collision_layer = Interactable.LAYER if here else 0


static func _belongs(id: String) -> Array:
	return {"throat": ["frog"], "stomach": ["spoon"], "knee": ["key"]}.get(id, [])


static func _owner_of(item: String) -> String:
	return {"frog": "throat", "spoon": "stomach", "key": "knee"}[item]


func _swing(id: String, open: bool) -> void:
	if _lids[id].is_empty():
		return
	if open:
		_ops[id].show()
	sound("hospital_surgery_hinge" if open else "hospital_surgery_latch", DOORS[id].at, -10.0)
	for lid: Node3D in _lids[id]:
		var axis: String = lid.get_meta(&"axis")
		create_tween().tween_property(lid, "rotation:" + axis, float(lid.get_meta(&"way")) * (OPEN if open else 0.0), 0.5).set_trans(Tween.TRANS_BACK if open else Tween.TRANS_SINE)
	if not open: # Nothing is drawn behind a shut door.
		await get_tree().create_timer(0.55, false).timeout
		if is_inside_tree() and active != id:
			_ops[id].hide()


func _new_op(id: String) -> HospitalSurgeryOp:
	var lift: HospitalSurgeryOpLift
	match id:
		"throat":
			lift = HospitalSurgeryOpLift.new()
			lift.corners = [Vector2(0.046, -0.04), Vector2(0.0, -0.034), Vector2(-0.036, -0.014), Vector2(0.0, 0.006), Vector2(0.034, 0.02), Vector2(0.0, 0.037), Vector2(-0.034, 0.033)]
			lift.things = [{"id": "frog", "at": 0.97}]
			lift.half_width = 0.0088
		"stomach":
			lift = HospitalSurgeryOpStomach.new()
			lift.corners = [Vector2(0.15, -0.058), Vector2(0.05, -0.062), Vector2(-0.08, -0.058), Vector2(-0.14, -0.03), Vector2(-0.08, -0.004), Vector2(0.04, -0.014), Vector2(0.13, 0.0), Vector2(0.134, 0.04), Vector2(0.06, 0.056), Vector2(-0.05, 0.042), Vector2(-0.13, 0.05)]
			lift.things = [{"id": "spoon", "at": 0.46}, {"id": "butterfly", "at": 0.94, "wanders": true}]
			lift.half_width = 0.0082
		"knee":
			lift = HospitalSurgeryOpLift.new()
			lift.corners = [Vector2(0.054, -0.047), Vector2(0.0, -0.05), Vector2(-0.046, -0.038), Vector2(-0.044, -0.01), Vector2(0.0, -0.007), Vector2(0.046, 0.002), Vector2(0.045, 0.03), Vector2(0.0, 0.037), Vector2(-0.042, 0.042)]
			lift.things = [{"id": "moth", "at": 0.5, "wanders": true}, {"id": "key", "at": 0.95}]
			lift.gates = [{"at": 0.17, "seconds": 3.6}, {"at": 0.74, "seconds": 2.9}]
			lift.half_width = 0.0078
		"heart":
			return HospitalSurgeryOpHeart.new()
		"lungs":
			return HospitalSurgeryOpLungs.new()
		"close":
			return HospitalSurgeryOpStitch.new()
	return lift


func _remake(id: String) -> void:
	if _ops.has(id):
		_ops[id].queue_free()
	var place: Dictionary = DOORS[id]
	var made := _new_op(id)
	made.body = self
	made.size = place.size
	made.transform = Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), place.at)
	add_child(made)
	made.build(done.has(id))
	made.said.connect(func(hint: String) -> void: _stations[id].say_hint(hint))
	made.finished.connect(func() -> void: _done(id))
	_ops[id] = made
	made.visible = id == "close" or active == id


func _make_door(id: String) -> void:
	var place: Dictionary = DOORS[id]
	var at: Vector3 = place.at
	var middle := Vector3(at.x, place.top, at.z)
	var size: Vector2 = place.size
	var far: float = place.far
	var spot := station(place.prompt, place.hint, Vector3(size.x, 0.07, size.y), middle + Vector3(0, 0.03, 0), middle + Vector3(0, far * 0.96, far * 0.3), middle + Vector3(0, -0.05, 0.0))
	spot.name = id.capitalize()
	spot.field_of_view = 40.0
	spot.began.connect(_begin.bind(id))
	spot.finished.connect(_end.bind(id))
	spot.pressed.connect(_on_event.bind(id))
	_stations[id] = spot
	_remake(id)
	_lids[id] = []
	if id == "close":
		return
	var lids: Array[Array] = [] # Hinge, middle of the lid from there, size, axis, way
	match id:
		"throat":
			lids = [[Vector3(0, 0, -size.y / 2), Vector3(0, 0, size.y / 2), size, "x", -1.0]]
		"heart", "knee":
			lids = [[Vector3(size.x / 2, 0, 0), Vector3(-size.x / 2, 0, 0), size, "z", -1.0]]
		"lungs":
			lids = [[Vector3(-size.x / 2, 0, 0), Vector3(size.x / 2, 0, 0), size, "z", 1.0]]
		"stomach":
			lids = [[Vector3(-size.x / 2, 0, 0), Vector3(size.x / 4, 0, 0), Vector2(size.x / 2, size.y), "z", 1.0], [Vector3(size.x / 2, 0, 0), Vector3(-size.x / 4, 0, 0), Vector2(size.x / 2, size.y), "z", -1.0]]
	for i: int in lids.size():
		var lid := pivot(middle + (lids[i][0] as Vector3) + Vector3(0, 0.004, 0), _chest)
		var inner: Vector3 = lids[i][1]
		var wide: Vector2 = lids[i][2]
		var made := pivot(inner, lid)
		rounded(Vector3(wide.x - 0.002, 0.008, wide.y - 0.002), 0.003, Vector3.ZERO, HospitalSurgery.WOOD, made)
		for side: float in [-1.0, 1.0]:
			box(Vector3(wide.x - 0.008, 0.002, 0.005), Vector3(0, 0.0045, side * (wide.y / 2 - 0.006)), HospitalSurgery.BRASS, made)
			box(Vector3(0.005, 0.002, wide.y - 0.008), Vector3(side * (wide.x / 2 - 0.006), 0.0045, 0), HospitalSurgery.BRASS, made)
			var along := Vector3(0, 0.003, side * wide.y * 0.3) if lids[i][3] == "z" else Vector3(side * wide.x * 0.3, 0.003, 0)
			var knuckle := cylinder(0.004, 0.022, -inner + along, HospitalSurgery.BRASS, made)
			knuckle.rotation = Vector3(PI / 2, 0, 0) if lids[i][3] == "z" else Vector3(0, 0, PI / 2)
		var edge := inner.normalized() * (absf(inner.x) + absf(inner.z)) * 0.72
		ball(0.006, edge + Vector3(0, 0.01, 0), HospitalSurgery.BRASS, made)
		rounded(Vector3(0.056, 0.0016, 0.017), 0.0006, Vector3(0, 0.005, 0), HospitalSurgery.ENAMEL, made)
		HospitalSurgery.weld(made)
		var plate := words(["", "STOMACH", "KEEP DRY"][i + 1] if id == "stomach" else id.to_upper(), 0.0105, Vector3(0, 0.0065, 0), Color("17307f"), "sign", made)
		plate.rotation.x = -PI / 2
		lid.set_meta(&"axis", lids[i][3])
		lid.set_meta(&"way", lids[i][4])
		_lids[id].append(lid)


func _on_event(event: InputEvent, id: String) -> void:
	var work := _ops[id]
	if work.is_done or active != id:
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		work.move(Vector2(motion.relative.x, -motion.relative.y) * HospitalSurgeryOp.REACH * Settings.mouse_sensitivity)
		return
	var click := event as InputEventMouseButton
	if (click != null and click.button_index == MOUSE_BUTTON_LEFT and click.pressed) or event.is_action_pressed(&"fire"):
		work.press()
	elif (click != null and click.button_index == MOUSE_BUTTON_LEFT and not click.pressed) or event.is_action_released(&"fire"):
		if work is not HospitalSurgeryOpLift: # Forceps stay shut until the next click.
			work.let_go()
		else:
			work.holding = false


func _make_head() -> void:
	_head = pivot(Vector3(0, 1.045, -0.665))
	_head.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP)
	var still := pivot(Vector3.ZERO, _head)
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.164, 0.218, 0.19), Blocks.material(HospitalSurgery.WOOD), 32))
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.172, 0.176, 0.19), Blocks.material("#2c1a10 r0.35"), 32), Vector3(0, 0.043, -0.021)) # Painted hair
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.05, 0.03, 0.03), Blocks.material("#2c1a10 r0.35"), 16), Vector3(0.026, 0.088, 0.052), Vector3(0, 0, -0.35))
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.023, 0.044, 0.034), Blocks.material(HospitalSurgery.WOOD), 16), Vector3(0, -0.01, 0.095)) # Nose
	HospitalSurgery.add(still, Shapes.sphere(Vector3(0.03, 0.02, 0.022), Blocks.material(HospitalSurgery.WOOD), 16), Vector3(0, -0.026, 0.098))
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.add(still, Shapes.sphere(Vector3(0.016, 0.046, 0.03), Blocks.material(HospitalSurgery.WOOD), 14), Vector3(side * 0.083, 0.0, 0.0)) # Ears
		HospitalSurgery.add(still, Blocks.cylinder_mesh(Vector3(0.017, 0.003, 0.017), HospitalSurgery.BRASS), Vector3(side * 0.081, -0.062, 0.012), Vector3(0, 0, PI / 2)) # Jaw rivets
		HospitalSurgery.add(still, Shapes.sphere(Vector3(0.034, 0.028, 0.008), Blocks.material("#b9552e r0.3"), 16), Vector3(side * 0.049, -0.024, 0.0725), Vector3(0, side * 0.62, 0)) # Cheeks
		HospitalSurgery.add(still, Shapes.sphere(Vector3(0.036, 0.021, 0.014), Blocks.material("#f1ead6 r0.25"), 18), Vector3(side * 0.034, 0.018, 0.0815), Vector3(0, side * 0.38, 0)) # Eyes
		HospitalSurgery.add(still, Shapes.sphere(Vector3(0.014, 0.015, 0.008), Blocks.material("#4a2f1a r0.15"), 14), Vector3(side * 0.034, 0.017, 0.087))
		var brow := pivot(Vector3(side * 0.036, 0.043, 0.084), _head)
		HospitalSurgery.bar(brow, [Vector3(-0.017, -0.001, -side * 0.003), Vector3(0, 0.003, 0.001), Vector3(0.017, -0.001, side * -0.002)], 0.0033, "#2c1a10 r0.5", 8)
		_brows.append(brow)
		var half := pivot(Vector3(0, -0.041, 0.097), _head)
		HospitalSurgery.bar(half, [Vector3(side * 0.002, 0, 0), Vector3(side * 0.014, 0.001, 0.0), Vector3(side * 0.028, -0.002, -0.006), Vector3(side * 0.041, 0.004, -0.015), Vector3(side * 0.047, 0.011, -0.02)], 0.0048, "#2c1a10 r0.5", 10)
		_mustache.append(half)
		var lid := pivot(Vector3(side * 0.034, 0.03, 0.0805), _head) # Brass eyelids, hinged above
		HospitalSurgery.add(lid, Shapes.sphere(Vector3(0.038, 0.024, 0.017), Blocks.material("#b5783f r0.25"), 18), Vector3(0, -0.012, 0.002), Vector3(0, side * 0.38, 0))
		HospitalSurgery.bar(lid, [Vector3(-0.016, -0.0165, 0.004), Vector3(0, -0.0205, 0.0095), Vector3(0.016, -0.0165, 0.004)], 0.0011, "#2c1a10 r0.5", 5)
		if side > 0.0:
			_lid_right = lid
	HospitalSurgery.bar(still, [Vector3(-0.024, -0.062, 0.083), Vector3(0, -0.066, 0.09), Vector3(0.024, -0.062, 0.083)], 0.0016, "#6e3c18 r0.4", 6) # Mouth
	HospitalSurgery.weld(still)
	_tie = pivot(Vector3(0, 1.139, -0.408))
	for side: float in [-1.0, 1.0]:
		HospitalSurgery.cut(_tie, [Vector2(0, -0.006), Vector2(side * 0.05, -0.023), Vector2(side * 0.056, 0), Vector2(side * 0.05, 0.023), Vector2(0, 0.006)], 0.011, HospitalSurgery.COBALT_CLOTH, Vector3.ZERO, Vector3(-PI / 2, 0, 0))
		for dot: Vector2 in [Vector2(0.02, 0.0), Vector2(0.034, 0.009), Vector2(0.034, -0.009), Vector2(0.046, 0.0)]:
			HospitalSurgery.add(_tie, Blocks.cylinder_mesh(Vector3(0.006, 0.0124, 0.006), HospitalSurgery.LINEN), Vector3(side * dot.x, 0, dot.y))
	HospitalSurgery.add(_tie, Blocks.rounded_mesh(Vector3(0.018, 0.017, 0.019), 0.005, HospitalSurgery.COBALT_CLOTH))
	HospitalSurgery.weld(_tie)


func _make_dish() -> void:
	var tray := Vector3(0.5, 1.052, 0.84)
	for item: Array in [["frog", Vector3(-0.09, 0.001, 0.03), 2.4], ["spoon", Vector3(0.02, 0.001, -0.05), 2.6], ["key", Vector3(0.09, 0.002, 0.04), 2.6]]:
		var spot := pivot(tray + (item[1] as Vector3))
		var model := HospitalSurgeryOpLift.thing(item[0])
		model.basis = Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP).scaled(Vector3.ONE * float(item[2]))
		spot.add_child(model)
		_dish[item[0]] = spot
	handle("Wind the frog", Vector3(0.08, 0.06, 0.08), Vector3(0, 0.02, 0), func(_player: Player) -> void: _hop(), _dish["frog"])
	handle("Look at the teaspoon", Vector3(0.1, 0.05, 0.06), Vector3(0, 0.02, 0), func(_player: Player) -> void:
		Captions.say(self, "HALE MEMORIAL CAFETERIA. DO NOT REMOVE."), _dish["spoon"])
	handle("Take the small key", Vector3(0.09, 0.05, 0.06), Vector3(0, 0.02, 0), func(player: Player) -> void:
		key_taken = true
		_show_dish()
		Hands.of(player).take(small_key()), _dish["key"])


static func small_key() -> Held:
	var held := Held.new(&"surgery_key", "Small key", Vector3(0.06, 0.02, 0.03))
	var model := HospitalSurgeryOpLift.thing("key")
	model.scale = Vector3.ONE * 2.6
	model.position.y = 0.005
	model.rotation.x = -PI / 2
	held.add_child(model)
	held.pose = Transform3D(Basis(Vector3.RIGHT, 0.9), Vector3(0.16, -0.19, -0.42))
	return held


func _hop() -> void:
	var frog := _dish["frog"]
	sound("hospital_surgery_croak", frog.position, -8.0)
	var home := frog.position.y
	var tween := create_tween()
	for i: int in 3:
		tween.tween_property(frog, "position:y", home + 0.045 / (i + 1), 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(frog, "rotation:y", frog.rotation.y + 0.5 * (i + 1), 0.18)
		tween.tween_property(frog, "position:y", home, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
