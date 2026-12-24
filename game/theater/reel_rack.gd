class_name ReelRack
extends Prop
## A slanted rack of film cans. Take one, and hang it back when you are done.

@export var holds: PackedStringArray = []

const STEP := 0.42
const TIERS := 3

var _slots: Array[Interactable] = []
var _cans: Array[Node3D] = []
var _in: Array[bool] = []


func _ready() -> void:
	remember()
	for i: int in holds.size():
		var column := floori(float(i) / TIERS)
		var at := Vector3((column - (ceili(float(holds.size()) / TIERS) - 1) / 2.0) * STEP, 1.62 - (i % TIERS) * 0.46, 0.09)
		var slot := handle("", Vector3(0.38, 0.38, 0.12), at, _use.bind(i))
		var tilt := pivot(Vector3.ZERO, slot)
		tilt.rotation.x = deg_to_rad(76)
		var can := Reels.can(holds[i])
		can.position.y = -0.01
		tilt.add_child(can)
		_cans.append(can)
		_slots.append(slot)
		_in.append(true)
	Blocks.light_from_probes(self)
	_update()


func _use(player: Player, i: int) -> void:
	if _in[i]:
		if Reels.carried(self) in holds:
			_put(player)
		_in[i] = false
		Hands.of(player).take(Reels.held(holds[i]))
	elif Reels.carried(self) == holds[i]:
		_put(player)
	else:
		# The can may have been put down on another floor. The rack never runs dry.
		_in[i] = true
		if Theater.of(self) != null and Theater.of(self).reel == holds[i]:
			_in[i] = false
			Captions.say(self, "That one is on the projector.")
	sound("film_can", _slots[i].position, -10.0)
	_update()


func _put(player: Player) -> void:
	var place := holds.find(Reels.carried(self))
	if place >= 0:
		Hands.of(player).discard()
		_in[place] = true


func _update() -> void:
	for i: int in holds.size():
		_cans[i].visible = _in[i]
		_slots[i].prompt = ("Take " if _in[i] else "Return ") + Theater.reel_title(holds[i])


func capture() -> Array:
	return _in


func restore(state: Array) -> void:
	for i: int in mini(state.size(), _in.size()):
		# Anything carried off the floor finds its own way back.
		_in[i] = state[i] or Theater.of(self) == null or Theater.of(self).reel != holds[i]
	_update()
