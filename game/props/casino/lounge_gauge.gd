class_name CasinoLoungeGauge
extends Prop
## The Stack Gauge: a brass rule that measures a plate, and over it the wall of fame. Ivy's
## plate has been at the top since the first night.
##
## The origin is on the floor against the wall behind it.

signal measured(tall: float)

const FAME: Array[Array] = [["IVY", 14.25], ["BUZZ HARKER", 12.5], ["FERRIS TOLL", 11.0], ["BEV LARK", 9.25], ["LENA QUILL", 6.5], ["GUS MARLOWE", 1.7]]
const TOP := 0.9
const PRIZE := 62

var best := 0.0
var beaten := false

var _rows: Label3D
var _marks: Label3D
var _slide: Node3D
var _spot: Node3D
var _use: Interactable
var _bulbs: CasinoBulbs
var _busy := false
var _voice: Voice


func _ready() -> void:
	remember()
	_slide = pivot(Vector3(0, TOP + 0.55, 0.16))
	rounded(Vector3(0.34, 0.014, 0.26), 0.005, Vector3(0, 0, 0.1), "pent_brass", _slide)
	rounded(Vector3(0.05, 0.05, 0.05), 0.01, Vector3(0, 0, -0.03), "#c8452f r0.35", _slide)
	var ticks := pivot(Vector3.ZERO)
	for i: int in 21:
		box(Vector3(0.05 if i % 5 == 0 else 0.026, 0.002, 0.002), Vector3(0.055, TOP + 0.024 + i * CasinoLoungePlate.INCH, 0.132), "#17130f r0.6", ticks)
		if i % 5 == 0:
			words(str(i), 0.026, Vector3(0.1, TOP + 0.024 + i * CasinoLoungePlate.INCH, 0.133), Color("17130f"), "sign").visibility_range_end = 4.0
	CasinoLoungeJoin.join(ticks, 6.0)
	_spot = pivot(Vector3(0, TOP, 0.27))
	_use = handle("Measure your plate", Vector3(0.5, 0.4, 0.4), Vector3(0, TOP + 0.2, 0.26), func(player: Player) -> void: measure(player))
	words("THE TALL PLATE CLUB", 0.075, Vector3(0, 2.52, 0.05), Color("ffe2a4"), "sign")
	_rows = words("", 0.056, Vector3(-0.5, 2.05, 0.05), Color("ffe2a4"), "sign_light")
	_rows.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_marks = words("", 0.056, Vector3(0.5, 2.05, 0.05), Color("ffe2a4"), "sign_light")
	_marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var ring := PackedVector3Array([Vector3(-0.62, 1.68, 0.05), Vector3(-0.62, 2.62, 0.05), Vector3(0.62, 2.62, 0.05), Vector3(0.62, 1.68, 0.05)])
	_bulbs = CasinoBulbs.along(self, ring, 0.1, CasinoBulbs.AMBER, 0.0, 0.014, true)
	_voice = Voice.add_to(self, Vector3(0, 2.0, 0.2))
	_show()


func capture() -> Variant:
	return {"best": best, "beaten": beaten}


func restore(state: Variant) -> void:
	best = float(state.get("best", 0.0))
	beaten = bool(state.get("beaten", false))
	_show()


func measure(player: Player) -> void:
	var held := CasinoLoungePlate.in_hand(player)
	if _busy:
		return
	if held == null:
		Captions.say(self, "It measures plates. Ivy's is the one to beat: 14¼ inches.")
		return
	_busy = true
	var pile := CasinoLoungePlate.plate_of(held).pile.duplicate()
	var tall := CasinoLoungePlate.inches(pile)
	Hands.of(player).discard()
	var plate := CasinoLoungePlate.new()
	_spot.add_child(plate)
	plate.set_pile(pile)
	sound("hotel_china", _spot.position, -8.0)
	var tween := create_tween()
	tween.tween_interval(0.3)
	tween.tween_property(_slide, "position:y", TOP + 0.024 + tall * CasinoLoungePlate.INCH + 0.008, 1.0).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(func() -> void:
		sound("casino_lounge_count", _slide.position, 0.0)
		_judge(tall, pile))
	tween.tween_interval(2.2)
	tween.tween_property(_slide, "position:y", TOP + 0.55, 0.6)
	tween.tween_callback(func() -> void:
		plate.queue_free()
		_busy = false
		if is_instance_valid(player) and player.is_inside_tree():
			CasinoLoungePlate.hold(player, pile))


func _judge(tall: float, pile: Array) -> void:
	var said := CasinoLoungePlate.measure(tall)
	if not pile.is_empty():
		Casino.book(self, "lounge")["plate"] = {"pile": pile}
	if tall > float(FAME[0][1]) and not beaten:
		beaten = true
		best = tall
		Casino.pay(self, PRIZE)
		sound("casino_lounge_record", Vector3(0, 2.0, 0.2), 2.0)
		_voice.speak("casino_lounge/record")
		var casino := Casino.of(self)
		if casino != null:
			casino.tell(&"won", {"id": "tall_plate", "by": PRIZE})
	elif tall > best:
		best = tall
		Captions.say(self, "%s. Your name goes on the wall." % said if place(tall) < FAME.size() else "%s. A start." % said)
	else:
		Captions.say(self, "%s. Your best is %s." % [said, CasinoLoungePlate.measure(best)])
	_show()
	measured.emit(tall)


## How many on the wall are taller.
static func place(tall: float) -> int:
	return FAME.filter(func(row: Array) -> bool: return float(row[1]) >= tall).size()


func _show() -> void:
	var rows: Array = FAME.duplicate()
	if best > 0.0:
		rows.append(["YOU", best])
		rows.sort_custom(func(a: Array, b: Array) -> bool: return float(a[1]) > float(b[1]))
	var names := PackedStringArray()
	var marks := PackedStringArray()
	for i: int in mini(rows.size(), 7):
		names.append("%d  %s" % [i + 1, rows[i][0]])
		marks.append(CasinoLoungePlate.measure(float(rows[i][1])).trim_suffix(" inches") + "\"")
	_rows.text = "\n".join(names)
	_marks.text = "\n".join(marks)
	_bulbs.chase(4.0 if beaten else 0.0)
