class_name FreightPacking
extends Prop
## The packing table. Anything small enough can be boxed, taped, tied and
## addressed to any stop in the tower, and comes out as a parcel that can ride
## the belts, be weighed and stamped, and be opened again.

enum { EMPTY, BOX, TAPE, STRING, ADDRESS, DONE }
const TOP := 0.92
const STEPS: Array[String] = ["", "[E] Fold the box around it", "Hold [E] and pull the tape across", "[E] Tie the string", "[A][D] Address     [E] Write it", ""]

var stage := EMPTY

var _spot: FreightSpot
var _station: PropStation
var _use: FreightHandle
var _box: Node3D
var _tape := 0.0
var _gun: Node3D
var _tag: Label3D
var _to := 0
var _stops: Array[Dictionary] = []
var _puller: AudioStreamPlayer3D
var _size := Vector3.ONE


func _ready() -> void:
	remember()
	_stops = Building.stops()
	_spot = FreightSpot.add(self, Vector3(0, TOP, 0.05), Vector3(0.7, 0.5, 0.5), "Put %s on the packing table")
	_spot.accepts = func(held: Held) -> bool: return held.size.x < 0.6 and held.size.y < 0.45 and held.size.z < 0.5
	_station = station("Pack it", "", Vector3(0.5, 0.2, 0.16), Vector3(-0.62, TOP + 0.13, 0.28), Vector3(0, 1.72, 0.72), Vector3(0, TOP, 0.02))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(_end)
	_gun = pivot(Vector3(-0.62, TOP, 0.24))
	var m := FreightMesh.new()
	m.look(0.2, 0.4).cyl(0.05, 0.05, Vector3(0, 0.03, 0), "#8f2f22", Vector3(90, 0, 0), 14).look(0.0, 0.5).cyl(0.045, 0.052, Vector3(0, 0.029, 0), "#c9a868", Vector3(90, 0, 0), 14).box(Vector3(0.16, 0.03, 0.03), Vector3(0.05, 0.0, 0), "#26282a")
	part(m.mesh(), Vector3.ZERO, _gun)
	_box = pivot(Vector3(0, TOP, 0.05))
	_puller = loop("loop_freight_tape", Vector3(0, TOP, 0), -8.0)
	_tag = words("", 0.02, Vector3(0, 1.3, 0), Color("25356b"), "hand")
	_tag.visible = false


func capture() -> Variant:
	return _spot.capture()


func restore(state: Variant) -> void:
	_spot.restore(state)


func spot() -> FreightSpot:
	return _spot


func _begin() -> void:
	if _spot.item == null:
		_station.say_hint("Put something on the table first     [Esc] Step back")
		stage = EMPTY
		return
	if _spot.item.id == FreightGoods.PARCEL:
		stage = ADDRESS
		_to = 0
	else:
		stage = BOX
	_spot.locked = true
	_hint()
	_show_address()


func _end() -> void:
	_puller.stop()
	_tag.visible = false
	_spot.locked = false
	_gun.position = Vector3(-0.62, TOP, 0.24)
	if stage > BOX and stage < ADDRESS:
		_finish("") # Closed and left without an address.
	stage = EMPTY
	for old: Node in _box.get_children():
		old.queue_free()
	if _spot.item != null:
		_spot.item.visible = true


func _hint() -> void:
	_station.say_hint(STEPS[stage] + "     [Esc] Step back")


func _on_pressed(event: InputEvent) -> void:
	if stage == ADDRESS and (event.is_action_pressed(&"left") or event.is_action_pressed(&"right")):
		_to = posmod(_to + (1 if event.is_action_pressed(&"right") else -1), _stops.size())
		sound("page", Vector3(0, TOP, 0), -18.0, 1.4)
		_show_address()
	elif event.is_action_pressed(&"fire") and not event.is_echo():
		match stage:
			BOX:
				_fold()
			STRING:
				sound("freight_string", Vector3(0, TOP, 0), -6.0)
				_draw(true, true)
				stage = ADDRESS
				_hint()
				_show_address()
			ADDRESS:
				sound("freight_write", Vector3(0, TOP, 0), -8.0)
				var stop := _stops[_to]
				_finish(_address(stop))
				stage = DONE
				_station.leave()


func _process(delta: float) -> void:
	if stage != TAPE:
		return
	var pulling := _station.is_held()
	if pulling != _puller.playing:
		if pulling:
			_puller.play()
		else:
			_puller.stop()
	if pulling:
		_tape = minf(_tape + delta * 0.9, 1.0)
		_draw(false, false)
	_gun.position = Vector3(lerpf(-_size.x / 2.0 - 0.04, _size.x / 2.0 + 0.04, _tape), TOP + _size.y, 0.05)
	if _tape >= 1.0:
		_puller.stop()
		sound("freight_tear", _gun.position, -8.0, 1.3)
		_gun.position = Vector3(-0.62, TOP, 0.24)
		stage = STRING
		_hint()


func _fold() -> void:
	sound("freight_carton", Vector3(0, TOP, 0), -6.0)
	var thing := _spot.item.size
	_size = Vector3(maxf(thing.x + 0.05, 0.2), maxf(thing.y + 0.04, 0.1), maxf(thing.z + 0.05, 0.17)).snapped(Vector3.ONE * 0.01)
	_spot.item.visible = false
	_tape = 0.0
	stage = TAPE
	_draw(false, false)
	_hint()


## The box as it is so far.
func _draw(taped: bool, tied: bool) -> void:
	for old: Node in _box.get_children():
		old.queue_free()
	var m := FreightMesh.new()
	m.look(0.0, 0.9).box(_size, Vector3.ZERO, FreightGoods.KRAFT[0]).box(Vector3(_size.x, 0.002, 0.004), Vector3(0, _size.y, 0), "#5a4228")
	var part_way := 1.0 if taped else _tape
	if part_way > 0.01:
		m.look(0.0, 0.5).box(Vector3(_size.x * part_way, 0.002, 0.045), Vector3(-_size.x * (1.0 - part_way) / 2.0, _size.y + 0.001, 0), "#c9a868")
	if tied:
		for side: float in [-1.0, 1.0]:
			m.look(0.0, 0.9).box(Vector3(0.005, _size.y + 0.008, _size.z + 0.008), Vector3(side * _size.x * 0.27, -0.002, 0), "#e2d6b8")
	part(m.mesh(), Vector3.ZERO, _box)


func _show_address() -> void:
	_tag.visible = stage == ADDRESS
	var stop := _stops[_to]
	_tag.text = _address(stop)
	_tag.position = Vector3(0, TOP + (_size.y if _spot.item.id != FreightGoods.PARCEL else _spot.item.size.y) + 0.012, 0.09)
	_tag.rotation.x = -PI / 2.0


func _address(stop: Dictionary) -> String:
	return ("%s\n" % stop.name if Visited.has(int(stop.level)) else "") + "Level %s" % stop.label


func _finish(to: String) -> void:
	var item := _spot.item
	if item.id == FreightGoods.PARCEL:
		item.data.to = to
		FreightGoods.dress(item)
		Blocks.light_from_probes(item)
		return
	var weight := FreightGoods.pounds(item) + 0.5
	var data := FreightGoods.new_parcel(to, _size, 0, weight)
	data.inside = FreightGoods.pack(item)
	_spot.clear()
	_spot.put(FreightGoods.parcel(data))
