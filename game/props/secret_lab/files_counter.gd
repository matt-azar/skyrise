extends Prop
## The days since the Article arrived, on cards turned by hand each morning.

const WAITED := 5598

var days := WAITED
var _cards: Array[Label3D] = []
var _flaps: Array[Node3D] = []


func _ready() -> void:
	ready.connect(LabFilesKit.letters.bind(self), CONNECT_ONE_SHOT)
	remember()
	var art := LabFilesArt.new()
	art.text("DAYS SINCE ARRIVAL", 0.06, Vector3(0, 0.15, 0.0415), "#e4dfcd r0.5")
	art.text("Change each morning at 8:00.  E.C.", 0.022, Vector3(0, -0.185, 0.0415), "#b7a27c r0.45", "typed")
	for i: int in 4:
		art.tube([Vector3(-0.27 + i * 0.18 - 0.03, 0.07, 0.045), Vector3(-0.27 + i * 0.18 - 0.03, 0.095, 0.06), Vector3(-0.27 + i * 0.18 - 0.03, 0.07, 0.07)], 0.003, "#a9adae r0.3 m0.85", 5)
		art.tube([Vector3(-0.27 + i * 0.18 + 0.03, 0.07, 0.045), Vector3(-0.27 + i * 0.18 + 0.03, 0.095, 0.06), Vector3(-0.27 + i * 0.18 + 0.03, 0.07, 0.07)], 0.003, "#a9adae r0.3 m0.85", 5)
	part(art.build(), Vector3.ZERO)
	for i: int in 4:
		var flap := pivot(Vector3(-0.27 + i * 0.18, 0.075, 0.056))
		for k: int in 3:
			box(Vector3(0.155, 0.225, 0.003), Vector3(0, -0.1125, -0.004 * k), "#e6dfc9 r0.9", flap)
		_cards.append(words("", 0.2, Vector3(0, -0.115, 0.0025), Color("26282a"), "sign", flap))
		_flaps.append(flap)
	handle("Turn the card", Vector3(0.8, 0.3, 0.08), Vector3(0, -0.03, 0.06), func(_player: Player) -> void:
		_count(days + 1)).name = "Cards"
	_show()


func capture() -> Variant:
	return days


func restore(state: Variant) -> void:
	days = int(state.days) if state is Dictionary else int(state)
	_show()


func _count(to: int) -> void:
	days = to
	sound("lab_files_flip", Vector3.ZERO, -5.0)
	var last := _flaps[3]
	var tween := create_tween()
	tween.tween_property(last, "rotation:x", -1.4, 0.12)
	tween.tween_callback(_show)
	tween.tween_property(last, "rotation:x", 0.0, 0.18)


func _show() -> void:
	var digits := "%04d" % days
	for i: int in 4:
		_cards[i].text = digits[i]
