class_name TapeSplicer
extends Prop
## The edit bench. Put three tapes in order and splice them into one reel, which
## the tape machine plays straight through. The station keeps your last reel.

var order: Array[String] = ["leader", "clouds", "ident"]
var spot := 0

var _station: PropStation
var _holders: Array[Node3D] = []
var _marker: Node3D
var _reel: Interactable
var _spool: Node3D
var _busy := false


func _ready() -> void:
	remember()
	for i: int in 3:
		_holders.append(pivot(Vector3(-0.42 + i * 0.42, 0.93, -0.1)))
	_marker = pivot(Vector3(0, 0.9, 0.1))
	box(Vector3(0.3, 0.006, 0.02), Vector3.ZERO, "#ffae3c g2.5", _marker)
	_station = station("Splice a reel", "[A] [D]  Which part      [W] [S]  Change the tape      [E]  Splice      [Esc]  Step away",
			Vector3(1.3, 0.4, 0.3), Vector3(0, 1.0, 0.1), Vector3(0, 1.45, 0.72), Vector3(0, 0.98, -0.05))
	_station.pressed.connect(_on_pressed)
	_station.began.connect(_begin)
	_station.finished.connect(func() -> void: _marker.hide())
	_spool = pivot(Vector3(0.62, 0.885, 0.2))
	cylinder(0.1, 0.028, Vector3.ZERO, "#3a2418 r0.35", _spool)
	cylinder(0.03, 0.034, Vector3.ZERO, "#c9652a r0.4", _spool)
	_reel = handle("Take your reel", Vector3(0.22, 0.12, 0.22), _spool.position, _take_reel)
	_marker.hide()
	_show()


func capture() -> Variant:
	return order


func restore(state: Variant) -> void:
	order.clear()
	for id: Variant in state as Array:
		order.append(String(id))
	_show()


## A tape in hand goes straight into the next part.
func _begin() -> void:
	var hands := Hands.of(_station.player)
	if TapeStock.is_tape(hands.item) and TapeStock.TAPES.has(TapeStock.name_of(hands.item)):
		order[spot] = TapeStock.name_of(hands.item)
		hands.discard()
		Captions.say(self, "Copied to part %d. The tape goes back on its shelf." % (spot + 1))
		spot = (spot + 1) % 3
	_marker.show()
	_show()


func _on_pressed(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"right"):
		spot = (spot + 1) % 3
	elif event.is_action_pressed(&"left"):
		spot = (spot + 2) % 3
	elif event.is_action_pressed(&"forward") or event.is_action_pressed(&"back"):
		var stock := TapeStock.TAPES.keys()
		var step := 1 if event.is_action_pressed(&"forward") else -1
		order[spot] = stock[posmod(stock.find(order[spot]) + step, stock.size())]
		sound("tv_clunk", _holders[spot].position, -14.0, 1.4)
	elif event.is_action_pressed(&"interact"):
		_splice()
	else:
		return
	_show()


func _splice() -> void:
	_busy = true
	sound("tv_thread", Vector3(0, 0.95, 0.1), -6.0)
	Captions.say(self, "Cut, tape, press. Cut, tape, press.")
	for holder: Node3D in _holders:
		var tween := create_tween()
		tween.tween_property(holder, "position:y", 0.9, 0.15)
		tween.tween_property(holder, "position:y", 0.93, 0.25)
	await get_tree().create_timer(1.3).timeout
	_busy = false
	Save.section("stations")[TapeStock.REEL_STORE] = order.duplicate()
	fact("spliced_reel")
	if _station.player != null:
		var by := _station.player
		_station.leave()
		_take_reel(by)
		Captions.say(self, "One reel, three parts. The machine is waiting.")
	_show()


func _take_reel(player: Player) -> void:
	if TapeStock.reel().is_empty():
		Captions.say(self, "Nothing spliced yet.")
		return
	Hands.of(player).take(TapeStock.make(TapeStock.REEL))


func _show() -> void:
	for i: int in 3:
		for old: Node in _holders[i].get_children():
			_holders[i].remove_child(old)
			old.queue_free()
		TapeStock.case(_holders[i], order[i])
		_holders[i].rotation.x = -0.25
	_marker.position.x = -0.42 + spot * 0.42
	_spool.visible = not TapeStock.reel().is_empty()
	_reel.enabled = _spool.visible
