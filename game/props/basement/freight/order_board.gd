class_name FreightOrder
extends Prop
## The shipping order on the foreman's board. Each line is a pallet and a place,
## and ticks itself when the pallet is set down there. Nothing depends on it but
## dock 3. The orders are in data/basement_freight/orders.json.

const FILE := "res://data/basement_freight/orders.json"

var order := 0
var done: Array[bool] = []

var _all: Array = []
var _title: Label3D
var _lines: Array[Label3D] = []
var _ticks: Array[Label3D] = []
var _stamp: Label3D
var _wait := 0.0


func _ready() -> void:
	add_to_group(&"freight_order")
	remember()
	_all = Building.read_json(FILE).orders
	_title = words("", 0.06, Vector3(0, 0.62, 0.02), Color("7a2a22"), "typed")
	for i: int in 3:
		var line := words("", 0.043, Vector3(-0.3, 0.44 - i * 0.17, 0.02), Color("25211c"), "typed")
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_lines.append(line)
		_ticks.append(words("", 0.12, Vector3(-0.38, 0.45 - i * 0.17, 0.022), Color("a03028"), "hand"))
	_stamp = words("FILLED", 0.13, Vector3(0.12, 0.2, 0.024), Color("a03028"), "bold")
	_stamp.rotation.z = 0.25
	handle("Tear off the order", Vector3(1.0, 0.9, 0.12), Vector3(0, 0.35, 0.04), func(_player: Player) -> void:
		if is_filled() and order < _all.size() - 1:
			order += 1
			_begin()
			sound("freight_tear", Vector3(0, 0.4, 0), -6.0)
		else:
			Captions.say(self, _all[order].hint if not is_filled() else "There are no more orders."))
	_begin()


func capture() -> Variant:
	return [order, done]


func restore(state: Variant) -> void:
	order = int(state[0])
	_begin()
	for i: int in done.size():
		done[i] = bool(state[1][i])
	_show()


func is_filled() -> bool:
	return done.all(func(one: bool) -> bool: return one)


func _begin() -> void:
	done.clear()
	for line: Dictionary in _all[order].lines:
		done.append(false)
	_show()


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	_wait = 0.4
	var changed := false
	for i: int in done.size():
		if not done[i] and _is_done(_all[order].lines[i]):
			done[i] = true
			changed = true
	if not changed:
		return
	_show()
	sound("freight_pencil", Vector3(0, 0.4, 0), -2.0)
	if is_filled():
		sound("freight_ping", Vector3(0, 0.8, 0), 0.0)
		Captions.say(self, _all[order].say)
		if order == 0:
			for node: Node in get_tree().get_nodes_in_group(&"freight_dock_doors"):
				if (node as FreightDockDoor).kind == "brick":
					(node as FreightDockDoor).release()


func _is_done(line: Dictionary) -> bool:
	var to := Vector3(line.at[0], line.at[1], line.at[2])
	var base := (get_parent() as Node3D).global_position
	var near := func(at: Vector3) -> bool:
		var away := at - base - to
		return absf(away.x) < line.near[0] and absf(away.z) < line.near[1] and absf(away.y) < 0.35
	if int(line.pallet) == 0: # A person.
		var player := get_tree().get_first_node_in_group(&"player") as Player
		return player != null and player.station == null and near.call(player.global_position)
	for node: Node in get_tree().get_nodes_in_group(&"freight_forklifts"):
		if (node as FreightForklift).carries(int(line.pallet)):
			return false
	for node: Node in get_tree().get_nodes_in_group(FreightPallet.GROUP):
		if (node as FreightPallet).number == int(line.pallet):
			return near.call((node as FreightPallet).global_position)
	return false


func _show() -> void:
	_title.text = "SHIPPING ORDER %s" % _all[order].number
	for i: int in 3:
		var used := i < done.size()
		_lines[i].text = String(_all[order].lines[i].text) if used else ""
		_ticks[i].text = "x" if used and done[i] else ""
	_stamp.visible = is_filled()
