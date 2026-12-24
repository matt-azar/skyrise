class_name CasinoBackDrawers
extends Prop
## Twenty-four safe-deposit drawers. Number 17 has an ivy leaf, and is the third number
## of the vault.

const ACROSS := 6
const SIZE := Vector3(0.295, 0.252, 0.32)
const PULL := 0.24
const IVY := 17
const INSIDE: Array[String] = [
	"A wedding ring, and a receipt for dinner for one.", "Nothing. It has been dusted.", "Thirty matchbooks, all from here.", "A letter that begins \"Dear Gus, you were right about the odds.\"",
	"One left cufflink.", "A deed to nine acres of desert. The map is blank.", "Somebody's good teeth.", "A harmonica in a sock.",
	"A system for roulette, in pencil. The last page says \"or not.\"", "A child's drawing of the comet. It is better than the sign.", "A wristwatch, face down. House rules.", "A lucky penny. There are eleven of them.",
	"A dog's collar: DICE.", "The deck Lou Pelt swore was unlucky. It is short a queen.", "Hob Pickett's good pliers. A note says he knows.", "A photograph of the showroom, waving.",
	"A pressed ivy leaf, and a card: \"In: 35. Out: one. The rest is hers whenever she likes.\"", "A corkscrew and an apology.", "A telephone number with too many digits.", "A paper crown.",
	"The Reverend's spare sermon. It takes four minutes.", "Dinah Vale's second-best eyelashes.", "Sand.", "Another key to drawer 24.",
]

var open_ := 0 # The one that is out, counted from 1.

var _drawers: Array[Node3D] = []
var _handles: Array[Interactable] = []
var _tween: Tween


func _ready() -> void:
	remember()
	for i: int in INSIDE.size():
		var home := _home(i)
		var drawer := pivot(home)
		var art := BowlingAssembly.new()
		var paint := "#7d8a88 r0.4 m0.5"
		art.rounded(Vector3(SIZE.x, SIZE.y, 0.014), 0.004, Vector3.ZERO, paint)
		for side: float in [-1.0, 1.0]:
			art.box(Vector3(0.006, 0.16, SIZE.z), Vector3(side * 0.128, -0.03, -SIZE.z / 2.0), paint)
		art.box(Vector3(0.256, 0.006, SIZE.z), Vector3(0, -0.108, -SIZE.z / 2.0), "#5b2a2a r0.4 m0.5")
		art.box(Vector3(0.256, 0.16, 0.006), Vector3(0, -0.03, -SIZE.z), paint)
		art.box(Vector3([0.12, 0.2, 0.09][i % 3], 0.02, [0.16, 0.12, 0.2][i % 3]), Vector3(0, -0.095, -0.13), ["#ecdcb6 r0.4 m0.5", "#7c5a34 r0.4 m0.5", "#3c5f55 r0.4 m0.5"][i % 3], Vector3(0, i * 23.0, 0))
		art.rounded(Vector3(0.085, 0.058, 0.004), 0.002, Vector3(0, 0.052, 0.008), "#d9a441 r0.4 m0.5")
		art.text(str(i + 1), 0.045, Vector3(0, 0.053, 0.0108), "#2a211a r0.4 m0.5", "sign")
		art.cylinder(0.018, 0.02, Vector3(0, -0.045, 0.015), "#d9a441 r0.4 m0.5", Vector3(90, 0, 0), 12)
		art.cylinder(0.008, 0.004, Vector3(0.09, -0.045, 0.009), "#2a211a r0.4 m0.5", Vector3(90, 0, 0), 8)
		if i + 1 == IVY:
			art.prism(PackedVector2Array([Vector2(0, -0.034), Vector2(0.018, -0.022), Vector2(0.034, -0.016), Vector2(0.022, 0), Vector2(0.026, 0.02), Vector2(0.01, 0.014), Vector2(0, 0.034), Vector2(-0.01, 0.014), Vector2(-0.026, 0.02), Vector2(-0.022, 0), Vector2(-0.034, -0.016), Vector2(-0.018, -0.022)]), 0.003, Vector3(-0.09, 0.04, 0.009), "#3f8a4c r0.4 m0.5")
		part(art.build(), Vector3.ZERO, drawer)
		_drawers.append(drawer)
		var one := handle("", Vector3(SIZE.x, SIZE.y, 0.03), Vector3(0, 0, 0.01), func(_player: Player) -> void: pull(i + 1), drawer)
		_handles.append(one)
	_show(true)


func capture() -> Variant:
	return {"open": open_}


func restore(state: Variant) -> void:
	open_ = int(state.get("open", 0))
	_show(true)


## Opens a drawer and shuts the one that was open, or shuts this one.
func pull(number: int) -> void:
	open_ = 0 if open_ == number else number
	sound("casino_back_drawer", _drawers[number - 1].position, -6.0, 1.0 if open_ > 0 else 1.15)
	_show()
	if open_ > 0:
		Captions.say(self, INSIDE[number - 1], 5.0)
		if number == IVY:
			Casino.book(self, "back")["drawer"] = true


func _home(i: int) -> Vector3:
	return Vector3((i % ACROSS - (ACROSS - 1) / 2.0) * 0.305, 1.462 - (i / ACROSS) * 0.262, 0.2)


func _show(instant := false) -> void:
	if _tween != null:
		_tween.kill()
	_tween = null
	if not instant:
		_tween = create_tween().set_parallel()
	for i: int in _drawers.size():
		var to := _home(i) + Vector3(0, 0, PULL if i + 1 == open_ else 0.0)
		_handles[i].prompt = ("Shut" if i + 1 == open_ else "Open") + " drawer %d" % (i + 1)
		if instant:
			_drawers[i].position = to
		else:
			_tween.tween_property(_drawers[i], "position", to, 0.35).set_trans(Tween.TRANS_SINE)
