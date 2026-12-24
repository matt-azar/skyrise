class_name HospitalSurgerySwabs
extends Prop
## The swab count: a blackboard, a jar of clean swabs and a rack of ten hooks. What
## goes out must come back, and the board says so. The origin is on the wall at the
## board's middle.

const HOOKS := 10

var out := 0
var back := 0

var _tally: Array[Label3D] = []
var _verdict: Label3D
var _hung: Array[Node3D] = []
var _hang: Interactable


func _ready() -> void:
	words("SWABS", 0.075, Vector3(0, 0.23, 0.024), Color("ece9de"), "sign")
	words("OUT", 0.05, Vector3(-0.34, 0.1, 0.024), Color("d8d8cc"), "hand")
	words("BACK", 0.05, Vector3(-0.34, -0.05, 0.024), Color("d8d8cc"), "hand")
	for i: int in 2:
		var tally := words("", 0.06, Vector3(-0.2, 0.1 - i * 0.15, 0.024), Color("ece9de"), "hand")
		tally.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		_tally.append(tally)
	_verdict = words("", 0.05, Vector3(0, -0.22, 0.024), Color("9fb6f0"), "hand")
	for i: int in HOOKS:
		var spot := pivot(Vector3(-0.45 + i * 0.1, -0.47, 0.07))
		HospitalSurgery.add(spot, Shapes.lathe(PackedVector2Array([Vector2(0.0, -0.11), Vector2(0.026, -0.1), Vector2(0.034, -0.06), Vector2(0.022, -0.02), Vector2(0.006, 0.0), Vector2(0, 0.0)]), Blocks.material(HospitalSurgery.LINEN), 9, Vector2(1, 0.5)))
		HospitalSurgery.bar(spot, [Vector3(0.012, -0.03, 0.012), Vector3(0.013, -0.09, 0.014)], 0.002, "#2f54b8 r0.95", 5) # Its marker thread
		HospitalSurgery.weld(spot)
		_hung.append(spot)
	handle("Take a clean swab", Vector3(0.2, 0.24, 0.2), Vector3(0.62, -0.42, 0.13), _take)
	_hang = handle("Hang the swab up", Vector3(1.0, 0.22, 0.14), Vector3(0, -0.5, 0.08), _use_rack)
	handle("Wipe the board", Vector3(1.0, 0.5, 0.05), Vector3(0, 0.05, 0.03), func(_player: Player) -> void:
		sound("bowling_chalkboard", Vector3.ZERO, -8.0)
		out = 0
		back = 0
		_show())
	remember()
	_show()


func capture() -> Variant:
	return {"out": out, "back": back}


func restore(state: Variant) -> void:
	var saved: Dictionary = state if state is Dictionary else {}
	out = int(saved.get("out", 0))
	back = clampi(int(saved.get("back", 0)), 0, HOOKS)
	_show()


func _take(player: Player) -> void:
	if Hands.has(self, "surgery_swab"):
		Captions.say(self, "One at a time.")
		return
	if out >= HOOKS:
		Captions.say(self, "All ten are out. Wipe the board and start again.")
		return
	out += 1
	var held := Held.new(&"surgery_swab", "Swab", Vector3(0.07, 0.03, 0.1))
	HospitalSurgery.add(held, Shapes.sphere(Vector3(0.075, 0.03, 0.095), Blocks.material(HospitalSurgery.LINEN), 12), Vector3(0, 0.015, 0))
	HospitalSurgery.bar(held, [Vector3(0.02, 0.029, -0.03), Vector3(0.022, 0.03, 0.03)], 0.002, "#2f54b8 r0.95", 5)
	Hands.of(player).take(held)
	sound("museum_cloth", Vector3(0.6, -0.4, 0.1), -14.0, 1.3)
	sound("bowling_chalk", Vector3.ZERO, -14.0)
	_show()


func _use_rack(player: Player) -> void:
	if Hands.has(self, "surgery_swab") and back < HOOKS:
		Hands.of(player).discard()
		back += 1
		sound("bowling_chalk", Vector3.ZERO, -14.0, 1.1)
		_show()
		if back == out:
			sound("hospital_surgery_time_up", Vector3.ZERO, -18.0, 1.3)
	else:
		Captions.say(self, "Everything that goes in comes out. It is the first rule." if back == 0 else "%d back. Every one accounted for." % back)


func _show() -> void:
	_tally[0].text = _marks(out)
	_tally[1].text = _marks(back)
	for i: int in HOOKS:
		_hung[i].visible = i < back
	_verdict.text = "" if out == 0 else "The count is right." if out == back else "One more than went out." if back > out else "%d still out." % (out - back)


static func _marks(count: int) -> String:
	var text := ""
	for i: int in count:
		text += "|" if i % 5 != 4 else "/  "
	return text if count > 0 else "0"
