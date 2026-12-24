class_name RestKitchenSink
extends RestKitchenWork
## Washing up, by hand. Dirty plates wait on the left, each is scrubbed over the tub, and
## clean ones go in the rack on the right. Plates that nobody used come back clean.

const WASH := Vector3(-0.02, 0.985, 0.02)
const PILE := Vector3(-1.15, 0.906, 0.04)
const RACK := Vector3(1.12, 0.906, 0.0)
const SPOTS := 15
const RACK_HOLDS := 12
const PLATE_WIDE := 0.137
const TILT := 0.42

var waiting := 3
## Plates that came back from Nobody's table.
var returned := 1
var racked := 2
## What is left of each spot on the plate in hand, from 1 to 0. Empty with no plate.
var dirt: Array[float] = []
var running: Array[bool] = [false, false]

var _plate: Node3D
var _spots: Array[MeshInstance3D] = []
var _brush: Node3D
var _pile: Node3D
var _rack: Node3D
var _streams: Array[MeshInstance3D] = []
var _taps: Array[Interactable] = []
var _water: AudioStreamPlayer3D
var _noise := 0.0
var _busy := false
var _was_returned := false


func _ready() -> void:
	remember()
	top = 1.0
	reach = Rect2(-1.3, -0.2, 2.6, 0.5)
	_build()
	open_station("Wash up", Vector3(1.1, 0.34, 0.5), Vector3(0, 1.06, 0.12), Vector3(0.0, 1.6, 0.52), Vector3(0.02, 0.97, 0.02), 58.0)
	thing("plate", "", WASH, 0.2)
	handle("Dirty plates", Vector3(0.44, 0.36, 0.5), PILE + Vector3(0, 0.18, 0), _add_plate)
	handle("Clean plates", Vector3(0.6, 0.34, 0.5), RACK + Vector3(0.05, 0.17, 0), func(_player: Player) -> void:
		Captions.say(self, "Nothing dry yet." if racked == 0 else ["Clean enough to see yourself, and only yourself.", "%d plates, all of them drier than wit." % racked, "Ivy stacks them by the lily, not by the rim."].pick_random()))
	FloorManager.when_complete(func() -> void:
		var restaurant := Personne.of(self)
		if restaurant != null:
			restaurant.news.connect(func(what: StringName, _about: Dictionary) -> void:
				if what == &"plate_back":
					returned += 1
					restaurant.when_unseen(self, PILE, _show)))
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return {"waiting": waiting, "returned": returned, "racked": racked, "dirt": dirt, "running": running}


func restore(state: Variant) -> void:
	var was: Dictionary = state
	waiting = int(was.get("waiting", 3))
	returned = int(was.get("returned", 0))
	racked = int(was.get("racked", 0))
	dirt.assign((was.get("dirt", []) as Array).map(func(left: float) -> float: return float(left)))
	for i: int in 2:
		_run(i, bool((was.get("running", [false, false]) as Array)[i]), true)
	_show()


func _build() -> void:
	for i: int in 2: # A brass tap for each tub.
		var x := -0.3 + 0.6 * i
		part(RestKitchen.kept("sink_tap", func() -> Mesh:
			return RestKitchen.join([[RestKitchen.turned([0, 0, 0.026, 0, 0.026, 0.01, 0.014, 0.016, 0.012, 0.06, 0.018, 0.07, 0, 0.08], RestKitchen.BRASS, 14), Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.2, -0.325))],
				[RestKitchen.bar([Vector3(0, 1.2, -0.27), Vector3(0, 1.215, -0.2), Vector3(0, 1.21, -0.12), Vector3(0, 1.18, -0.09), Vector3(0, 1.15, -0.085)], 0.012, RestKitchen.BRASS, 8), Vector3.ZERO],
				[RestKitchen.bar([Vector3(0, 1.21, -0.25), Vector3(0, 1.27, -0.25)], 0.007, RestKitchen.BRASS), Vector3.ZERO], [RestKitchen.bar([Vector3(-0.045, 1.27, -0.25), Vector3(0.045, 1.27, -0.25)], 0.008, RestKitchen.CHINA), Vector3.ZERO]])), Vector3(x, 0, 0))
		var stream := cylinder(0.0065, 0.42, Vector3(x, 0.94, -0.085), "#d8ecf4 r0.05 a0.5")
		stream.hide()
		_streams.append(stream)
		_taps.append(handle("", Vector3(0.16, 0.18, 0.24), Vector3(x, 1.24, -0.2), func(_player: Player) -> void: _run(i, not running[i])))
		var label := words("CHAUD" if i == 0 else "FROID", 0.02, Vector3(x, 1.09, -0.323), Color("5a4a30"), "deco")
		label.visibility_range_end = 5.0
		part(RestKitchen.block(Vector3(0.54, 0.004, 0.6), "#a9c2bd r0.08 a0.75"), Vector3(x, 0.76, 0))
		for k: int in 12: # Suds.
			part(RestKitchen.orb(Vector3(1.0, 0.6, 1.0) * (0.04 + 0.024 * (k % 4)), "#f4f8f6 r0.3 a0.8", 12), Vector3(x + 0.2 * sin(k * 2.4), 0.765, 0.22 * cos(k * 1.7)))
	_water = loop("loop_water_tap", Vector3(0, 1.0, 0), -14.0, 9.0)
	_plate = pivot(WASH)
	_plate.rotation.x = TILT
	part(RestKitchen.kept("plate", plate_mesh), Vector3.ZERO, _plate)
	for i: int in SPOTS:
		var way := i * 2.4
		var far := 0.03 * sqrt(float(i))
		var spot := part(RestKitchen.orb(Vector3(0.05, 0.005, 0.04), ["#7a4a1c r0.4", "#94501e r0.35", "#c08a30 r0.3", "#5c3a1a r0.5"][i % 4], 9), Vector3(cos(way) * far, 0.0125 + 0.05 * maxf(far - 0.085, 0.0) * 4.0, sin(way) * far), _plate)
		spot.rotation.y = way
		_spots.append(spot)
	_brush = pivot(Vector3(0.2, 1.0, 0.1))
	part(RestKitchen.kept("scrubber", func() -> Mesh:
		return RestKitchen.join([[RestKitchen.block(Vector3(0.05, 0.016, 0.11), RestKitchen.OAK, 0.007), Vector3(0, 0.03, 0)], [RestKitchen.block(Vector3(0.042, 0.022, 0.1), "#e6d3a4 r0.95"), Vector3(0, 0.011, 0)], [RestKitchen.bar([Vector3(0, 0.032, 0.05), Vector3(0, 0.05, 0.12), Vector3(0.01, 0.06, 0.22)], 0.009, RestKitchen.OAK), Vector3.ZERO]])), Vector3.ZERO, _brush)
	_pile = pivot(PILE)
	_rack = pivot(RACK)
	var wires: Array = []
	for i: int in RACK_HOLDS + 1:
		wires.append([RestKitchen.bar([Vector3(-0.32 + i * 0.05, 0.0, -0.12), Vector3(-0.32 + i * 0.05, 0.1, -0.06), Vector3(-0.32 + i * 0.05, 0.0, 0.02)], 0.003, RestKitchen.BRASS, 5), Vector3.ZERO])
	wires.append([RestKitchen.bar([Vector3(-0.34, 0.004, -0.14), Vector3(0.32, 0.004, -0.14), Vector3(0.32, 0.004, 0.14), Vector3(-0.34, 0.004, 0.14), Vector3(-0.34, 0.004, -0.14)], 0.005, RestKitchen.BRASS), Vector3.ZERO])
	part(RestKitchen.join(wires), RACK)


static func plate_mesh() -> Mesh:
	return RestKitchen.join([[RestKitchen.turned([0, 0, 0.075, 0, 0.09, 0.006, 0.136, 0.02, 0.137, 0.023, 0.088, 0.011, 0, 0.009], RestKitchen.CHINA, 26), Vector3.ZERO], [RestKitchen.turned([0.121, 0.0195, 0.131, 0.0228], RestKitchen.PEACOCK, 26), Vector3.ZERO]])


func _run(i: int, now: bool, quietly := false) -> void:
	running[i] = now
	_streams[i].visible = now
	_taps[i].prompt = "%s the %s tap" % ["Turn off" if now else "Turn on", "hot" if i == 0 else "cold"]
	RestKitchen.play(_water, true in running)
	if quietly:
		return
	sound("hotel_tap_squeak", Vector3(-0.3 + 0.6 * i, 1.24, -0.2), -12.0)
	if now and i == 0 and randf() < 0.3:
		Captions.say(self, "It sticks. Then it runs hot at once.")


func _add_plate(player: Player) -> void:
	if Hands.has(self, "dirty_plate"):
		Hands.of(player).discard()
		waiting += 1
		sound("hotel_china", PILE, -6.0, 0.9)
		_show()
		return
	Captions.say(self, "All washed." if waiting + returned == 0 else "%d to wash. Somebody has to, and Ivy says it needn't be her." % (waiting + returned))


# --- At work


func _begin() -> void:
	work.say_hint("Hold and scrub the plate until it shines      [Q]  Step back")
	if dirt.is_empty():
		_next()


func _offers(id: String) -> String:
	if _busy or id != "plate":
		return ""
	return "Hold and scrub" if not dirt.is_empty() else "Nothing left to wash" if waiting + returned == 0 else ""


func _next() -> void:
	dirt.clear()
	if waiting > 0:
		waiting -= 1
		for i: int in SPOTS:
			dirt.append(1.0 if i % 5 != 4 else 0.6)
	elif returned > 0: # Clean already. One is supposed to scrub it all the same.
		returned -= 1
		for i: int in SPOTS:
			dirt.append(0.0)
	_show()


func _work(_delta: float) -> void:
	var scrubs := is_working() and not dirt.is_empty() and not _busy
	var way := hand
	if work.is_held() and not down: # By key, the brush goes round by itself.
		var clock := Engine.get_physics_frames() * 0.09
		way = WASH + Vector3(cos(clock) * 0.07, 0, sin(clock * 1.31) * 0.07)
	var on := Vector3(clampf(way.x - WASH.x, -0.2, 0.2), 0, clampf(way.z - WASH.z, -0.16, 0.16))
	_brush.position = WASH + Vector3(on.x, 0.018 - on.z * sin(TILT) + (0.0 if scrubs else 0.05), on.z * cos(TILT))
	_brush.rotation = Vector3(TILT, sin(on.x * 9.0) * 0.4, 0)
	if not scrubs or effort <= 0.0:
		return
	_noise -= effort
	if _noise < 0.0:
		_noise = 0.14
		sound("restaurant_kitchen_scrub", WASH, -16.0, randf_range(0.9, 1.15))
	var left := 0.0
	for i: int in SPOTS:
		var spot := _spots[i].position
		if Vector2(spot.x - on.x, spot.z - on.z).length() < 0.062:
			dirt[i] = maxf(dirt[i] - effort * 4.0, 0.0)
		left += dirt[i]
	_draw_spots()
	if left <= 0.0:
		_rinse()


func _rinse() -> void:
	_busy = true
	sound("restaurant_kitchen_squeak", WASH, -10.0, randf_range(0.95, 1.1))
	if _was_returned:
		Captions.say(self, "This one was clean already.")
	var go := create_tween().set_trans(Tween.TRANS_SINE)
	go.tween_interval(0.25)
	go.tween_callback(func() -> void: sound("restaurant_kitchen_squeak", WASH, -10.0, 1.25))
	go.tween_property(_plate, "position", WASH + Vector3(0.5, 0.2, 0), 0.25)
	go.parallel().tween_property(_plate, "rotation", Vector3(0, 0, -PI / 2.0 + 0.12), 0.25)
	go.tween_property(_plate, "position", RACK + Vector3(-0.3 + 0.05 * (racked % RACK_HOLDS), 0.14, -0.04), 0.3)
	go.tween_callback(func() -> void:
		sound("hotel_china", RACK, -12.0, 1.1)
		racked = racked + 1 if racked < RACK_HOLDS else 1 # A full rack is put away.
		_plate.position = WASH
		_plate.rotation = Vector3(TILT, 0, 0)
		_busy = false
		_next()
		if dirt.is_empty():
			Captions.say(self, "That is all of them. The sink looks surprised."))


func _draw_spots() -> void:
	for i: int in SPOTS:
		var left := dirt[i] if i < dirt.size() else 0.0
		_spots[i].visible = left > 0.01
		_spots[i].scale = Vector3(0.3 + 0.7 * left, maxf(left, 0.05), 0.3 + 0.7 * left)


func _show() -> void:
	_plate.visible = not dirt.is_empty()
	_was_returned = not dirt.is_empty() and dirt.max() <= 0.0
	_draw_spots()
	for old: Node in _pile.get_children() + _rack.get_children():
		old.queue_free()
	for i: int in mini(waiting + returned, 10):
		var one := part(RestKitchen.kept("plate", plate_mesh), Vector3(0.012 * sin(i * 2.4), 0.019 * i, 0.012 * cos(i * 1.9)), _pile)
		one.rotation = Vector3(0.03 * sin(i), i, 0.03 * cos(i))
		if i >= returned: # Theirs are at the bottom, without a mark on them.
			for k: int in 4:
				part(RestKitchen.orb(Vector3(0.04, 0.006, 0.03), ["#7a4a1c r0.4", "#c08a30 r0.3"][k % 2], 8), Vector3(cos(k * 2.4 + i), 0.0, sin(k * 2.4 + i)) * 0.04 + Vector3(0, 0.012, 0), one)
	for i: int in racked:
		part(RestKitchen.kept("plate", plate_mesh), Vector3(-0.3 + 0.05 * i, 0.14, -0.04), _rack).rotation.z = -PI / 2.0 + 0.12
