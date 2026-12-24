extends "res://game/props/mall/video/shop.gd"
## The returns bin. It is full of tapes nobody rewound. Rewind them and put
## them through the slot, and the store will think well of you.

const Tapes := preload("res://game/props/mall/video/tapes.gd")
const WAITING: Array[String] = ["patient_snail", "grout", "tuesday", "honk", "haunted_house", "denise", "toast", "love_fax"]
const GOAL := 5
const COUNT := "mall.video.rewound"

var _taken: Array = []
var _pile: Array[Node3D] = []
var _bin: Interactable
var _slot: Interactable


func _ready() -> void:
	remember()
	words("RETURNS", 0.09, Vector3(0, 0.955, 0.262), Color("1d1f24"), "bold")
	words("Rewound? Really?", 0.045, Vector3(0, 0.885, 0.262), Color("6a1420"), "hand")
	var random := RandomNumberGenerator.new()
	random.seed = 4
	for i: int in WAITING.size():
		var one := pivot(Vector3(-0.17 + (i % 4) * 0.115, 0.42 + (i / 4) * 0.05, 0.02 + random.randf_range(-0.04, 0.04)))
		one.rotation = Vector3(random.randf_range(-0.2, 0.2), random.randf_range(-0.7, 0.7), random.randf_range(-0.15, 0.15))
		box(Tapes.SIZE, Vector3.ZERO, "#141418 r0.35", one)
		if WAITING[i] == "tuesday":
			box(Vector3(0.08, 0.002, 0.03), Vector3(0, 0.0135, -0.03), "#e8e2d0 r0.9", one)
		else:
			part(cards([[Tapes.cell(Tapes.find(WAITING[i])), Vector2(Tapes.SIZE.x, Tapes.SIZE.z), Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0135, 0))]], paper("video_covers", 0.16, 0.35)), Vector3.ZERO, one)
		_pile.append(one)
	_bin = handle("", Vector3(0.56, 0.3, 0.42), Vector3(0, 0.48, 0.06), _take)
	_slot = handle("Return a tape", Vector3(0.5, 0.3, 0.1), Vector3(0, 0.82, 0.24), _return)
	_refresh()


func capture() -> Variant:
	return _taken


func restore(state: Variant) -> void:
	if state is Array:
		_taken = (state as Array).map(func(one: Variant) -> int: return int(one))
		_refresh()


func _refresh() -> void:
	for i: int in _pile.size():
		_pile[i].visible = not _taken.has(i)
	var left := WAITING.size() - _taken.size()
	_bin.prompt = "Take a returned tape (%d)" % left if left > 0 else "The bin is empty"


func _take(player: Player) -> void:
	for i: int in range(WAITING.size() - 1, -1, -1):
		if not _taken.has(i):
			_taken.append(i)
			_refresh()
			sound("mall_v_tape_take", Vector3(0, 0.5, 0), -8.0)
			var held := Tapes.hold(WAITING[i], 0.0 if WAITING[i] == "tuesday" else 36.0)
			held.data["returned"] = true
			Hands.of(player).take(held)
			if WAITING[i] == "tuesday":
				Captions.say(self, "This one has no box.")
			return
	Captions.say(self, "Everything has been brought back. Everything they know about.")


func _return(player: Player) -> void:
	var held := Hands.carried(self)
	if held == null or not String(held.id).begins_with("tape:"):
		sound("mall_v_flap", Vector3(0, 0.82, 0.2), -6.0)
		return
	if held.data.tape == "tuesday":
		sound("wrong", Vector3(0, 0.82, 0.2), -8.0)
		Captions.say(self, "The slot will not take it. It was never rented out.")
		return
	if float(held.data.at) > 0.5:
		sound("wrong", Vector3(0, 0.82, 0.2), -8.0)
		Captions.say(self, "The slot gives it back. It has not been rewound.")
		return
	Hands.of(player).discard()
	sound("mall_v_flap", Vector3(0, 0.82, 0.2), -2.0)
	var count := int(Facts.value(COUNT, 0)) + 1
	Facts.put(COUNT, count)
	if count < GOAL:
		Captions.say(self, "Rewound and returned: %d. Somebody will be glad." % count)
	elif count == GOAL:
		await wait(0.6)
		sound("mall_v_fanfare", Vector3(0, 1.2, 0), -2.0)
		Captions.say(self, "Five tapes. The picture frame by the counter has changed.", 5.0)
	else:
		Captions.say(self, "Tape number %d. There is no higher honor. They looked." % count)
