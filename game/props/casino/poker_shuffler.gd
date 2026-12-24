class_name CasinoPokerShuffler
extends Prop
## The Quill System's card shuffler: a cream and chrome box with a window. Pull the lever, and
## the pack in it is mixed. Then the top card can be looked at.

var deck: Array[int] = []
var running := false
var pulls := 0

var _lever: Node3D
var _packs: Array[MeshInstance3D] = []
var _rollers: Array[Node3D] = []
var _lamp: MeshInstance3D
var _top: HotelPlayingCard
var _tray: Interactable


func _ready() -> void:
	rounded(Vector3(0.42, 0.24, 0.26), 0.035, Vector3(0, 1.02, 0), "#ecdcb6 r0.3")
	rounded(Vector3(0.43, 0.02, 0.27), 0.008, Vector3(0, 0.935, 0), "chrome")
	box(Vector3(0.3, 0.13, 0.004), Vector3(0, 1.045, 0.129), "#1a1410 r0.5")
	words("QUILL SYSTEM  NO. 4", 0.017, Vector3(0, 0.962, 0.132), Color("7c1e26"), "deco")
	for side: int in [-1, 1]:
		_packs.append(box(Vector3(0.075, 0.05, 0.02), Vector3(side * 0.1, 1.03, 0.134), "#f3ecd9 r0.7"))
		var roller := pivot(Vector3(side * 0.045, 1.085, 0.136))
		cylinder(0.014, 0.012, Vector3.ZERO, "#8a2a20 r0.6", roller).rotation.x = PI / 2.0
		box(Vector3(0.004, 0.024, 0.014), Vector3.ZERO, "chrome", roller)
		_rollers.append(roller)
	_packs.append(box(Vector3(0.075, 0.05, 0.02), Vector3(0, 1.005, 0.134), "#f3ecd9 r0.7"))
	_packs[2].scale.y = 0.05
	box(Vector3(0.31, 0.14, 0.002), Vector3(0, 1.045, 0.147), "glass")
	_lamp = ball(0.012, Vector3(-0.17, 1.145, 0.02), "#2f6b3a r0.3")
	_lever = pivot(Vector3(0.225, 1.0, 0))
	cylinder(0.007, 0.16, Vector3(0.01, 0.08, 0), "chrome", _lever)
	ball(0.02, Vector3(0.01, 0.17, 0), "#c8452f r0.25", _lever)
	handle("Pull the lever", Vector3(0.12, 0.26, 0.16), Vector3(0.24, 1.08, 0), func(_player: Player) -> void: pull())
	rounded(Vector3(0.13, 0.016, 0.13), 0.006, Vector3(-0.3, 0.918, 0.03), "walnut")
	_tray = handle("Turn the top card", Vector3(0.16, 0.12, 0.18), Vector3(-0.31, 0.95, 0.03), func(_player: Player) -> void: turn_top())
	box(Vector3(0.073, 0.0155, 0.102), Vector3(-0.3, 0.9345, 0.03), "#f3ecd9 r0.7")
	deck = HotelPlayingCard.shuffled()
	_show_top(false)


func pull() -> void:
	if running:
		return
	running = true
	pulls += 1
	_tray.enabled = false
	sound("casino_poker_machine", Vector3(0, 1.0, 0.1), -4.0)
	var move := create_tween()
	move.tween_property(_lever, "rotation:x", 1.0, 0.18)
	move.tween_property(_lever, "rotation:x", 0.0, 0.5).set_trans(Tween.TRANS_BACK)
	var mix := create_tween().set_parallel()
	for i: int in 2:
		_packs[i].scale.y = 1.0
		mix.tween_property(_packs[i], "scale:y", 0.03, 1.7).set_delay(0.25)
		mix.tween_property(_rollers[i], "rotation:z", _rollers[i].rotation.z + (18.0 if i == 0 else -18.0), 1.8).set_delay(0.2)
	mix.tween_property(_packs[2], "scale:y", 1.0, 1.7).from(0.05).set_delay(0.25)
	mix.tween_property(_top, "position", Vector3(0, 1.0, 0.0), 0.2)
	await get_tree().create_timer(2.2, false).timeout
	deck = HotelPlayingCard.shuffled()
	_show_top(false)
	sound("hotel_bell", Vector3(0, 1.1, 0), -18.0, 1.6)
	_packs[2].scale.y = 0.05
	for i: int in 2:
		_packs[i].scale.y = 1.0
	Captions.say(self, "A fresh pack. The machine guarantees it is in no order at all.", 3.0)
	running = false
	_tray.enabled = true


func turn_top() -> void:
	if running:
		return
	if _top.face_up:
		deck.push_front(deck.pop_back())
		_show_top(false)
		sound("hotel_card", _top.position, -12.0)
		return
	_top.slide(_top.position, true)
	_tray.prompt = "Put it at the bottom"
	Captions.say(self, "The %s." % HotelPlayingCard.title(_top.code), 2.0)


func _show_top(up: bool) -> void:
	if _top != null:
		_top.queue_free()
	_top = HotelPlayingCard.make(deck[-1], up)
	_top.position = Vector3(-0.3, 0.944, 0.03)
	add_child(_top)
	_tray.prompt = "Turn the top card"
