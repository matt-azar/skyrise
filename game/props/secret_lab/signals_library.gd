class_name LabSignalsLibrary
extends Prop
## The tape library. Every signal that has been taped hangs here, to be played again.

const PLACES := 12

var _net: LabSignals
var _pegs: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _names: Array[Label3D] = []
var _look := 0.0


func _ready() -> void:
	part(LabSignalsKit.panel("library"), Vector3(0, 1.965, 0.187))
	for i: int in PLACES:
		var at := Vector3(-0.39 + (i % 4) * 0.26, 1.73 - (i / 4) * 0.31, 0.06)
		var peg := pivot(at)
		peg.rotation.x = PI / 2.0
		LabSignalsKit.reel(self, peg, 0.11)
		_pegs.append(peg)
		_names.append(words("", 0.021, at + Vector3(0, -0.142, 0.118), Color("2b2822"), "typed"))
		var pick := handle("Take the reel", Vector3(0.23, 0.24, 0.12), at + Vector3(0, 0, 0.02), _take.bind(i))
		pick.name = "Reel%d" % (i + 1)
		_handles.append(pick)
	_offer()
	set_process(false)
	FloorManager.when_complete(func() -> void:
		_net = LabSignals.of(self)
		if _net != null:
			_net.changed.connect(func(what: StringName) -> void:
				if what in [&"tapes", &"loaded"]:
					_offer())
			_offer()
			set_process(true))


## The tapes in the order they hang.
func keys() -> Array:
	return _net.tapes.keys().slice(0, PLACES) if _net != null else []


func _process(delta: float) -> void:
	_look -= delta
	if _look <= 0.0 and _net.is_near():
		_look = 0.5
		_offer()


func _offer() -> void:
	var tapes := keys()
	for i: int in PLACES:
		var key: String = tapes[i] if i < tapes.size() else ""
		var here := not key.is_empty() and _net.loaded != key and not LabSignalsReel.is_out(self, key)
		_pegs[i].visible = here
		_names[i].text = _net.label_of(key) if not key.is_empty() else ""
		_handles[i].enabled = here
		_handles[i].collision_layer = Interactable.LAYER if here else 0
		if here:
			_handles[i].prompt = "Take the reel: %s" % _net.label_of(key).to_lower()


func _take(player: Player, which: int) -> void:
	var tapes := keys()
	if which < tapes.size():
		sound("lab_signals_reel_off", _pegs[which].position, -6.0)
		Hands.of(player).take(LabSignalsReel.held(_net, tapes[which], self))
		_offer()
