class_name CasinoNeonHooks
extends Prop
## The wall where finished signs hang and stay. Each place has two hooks and a cord.

const SPOTS := 8
const ACROSS := 1.62
const ROWS: Array[float] = [2.3, 1.45]

var signs: Array = [] # A dictionary for each place, empty if nothing hangs there.

var _places: Array[Node3D] = []
var _pieces: Array[CasinoNeonPiece] = []
var _faces: Array[Interactable] = []
var _hooks: Array[Interactable] = []
var _hum: AudioStreamPlayer3D


func _ready() -> void:
	for i: int in SPOTS:
		var at := Vector3((i % 4 - 1.5) * ACROSS, ROWS[i / 4], 0.12)
		signs.append({})
		_pieces.append(null)
		_places.append(pivot(at))
		_faces.append(handle("Hang a sign here", Vector3(1.4, 0.6, 0.12), at + Vector3(0, -0.06, 0), _use.bind(i)))
		_hooks.append(handle("Take it down", Vector3(0.5, 0.13, 0.12), at + Vector3(0, 0.32, 0), _take.bind(i)))
	# Hob's own, to show how it's done.
	signs[1] = {"piece": {"kind": "word", "word": "HOB", "wobble": [0.0, 0.0, 0.0], "glass": "clear", "gas": "neon"}, "on": true}
	remember()
	_show()


func _use(player: Player, i: int) -> void:
	if not (signs[i] as Dictionary).is_empty():
		signs[i].on = not signs[i].on
		sound("casino_neon_strike" if signs[i].on else "casino_neon_off", _places[i].position, -8.0)
		_pieces[i].power(0.0)
		if signs[i].on:
			_pieces[i].strike()
		_label()
		return
	var piece := CasinoNeonPiece.carried(self)
	if piece.is_empty():
		Captions.say(self, "Two hooks and a cord, waiting. Bend something at the bench.", 3.5)
		return
	Hands.of(player).discard()
	signs[i] = {"piece": piece, "on": true}
	sound("casino_neon_hang", _places[i].position)
	_show()
	_pieces[i].strike()
	Captions.say(self, "It hangs a little crooked. It will do that until you stop looking at it.", 4.0)


func _take(player: Player, i: int) -> void:
	if (signs[i] as Dictionary).is_empty():
		return
	Hands.of(player).take(CasinoNeonPiece.held(signs[i].piece))
	signs[i] = {}
	sound("casino_neon_hang", _places[i].position, 0.0, 1.1)
	_show()


func _show() -> void:
	for i: int in SPOTS:
		if _pieces[i] != null:
			_pieces[i].queue_free()
			_pieces[i] = null
		if (signs[i] as Dictionary).is_empty():
			continue
		_pieces[i] = CasinoNeonPiece.new(signs[i].piece)
		_places[i].add_child(_pieces[i])
		_pieces[i].power(1.0 if signs[i].on else 0.0)
	_label()


func _label() -> void:
	var lit := false
	for i: int in SPOTS:
		var taken := not (signs[i] as Dictionary).is_empty()
		_faces[i].prompt = "Hang a sign here" if not taken else "Switch it off" if signs[i].on else "Switch it on"
		_hooks[i].enabled = taken
		_hooks[i].collision_layer = Interactable.LAYER if taken else 0
		lit = lit or (taken and signs[i].on)
	if _hum == null:
		_hum = loop("loop_casino_neon_buzz", Vector3(0, 1.8, 0.1), -24.0, 5.0)
	if _hum.playing != lit:
		_hum.playing = lit


func capture() -> Dictionary:
	return {"signs": signs.duplicate(true)}


func restore(state: Dictionary) -> void:
	var kept: Array = state.get("signs", [])
	for i: int in SPOTS:
		signs[i] = (kept[i] as Dictionary).duplicate(true) if i < kept.size() else signs[i]
	_show()
