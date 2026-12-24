class_name LullBandLeader
extends Prop
## The bandleader's stand at the front of the stage: tonight's list, from which the player
## calls a tune, and the sign about ten minutes.

const HIDDEN: Dictionary[String, String] = {
	"st_louis_blues": "Andante, by a Mr. Handy", "after_youve_gone": "Reflections on a Departure", "royal_garden_blues": "Pastoral: A Royal Garden",
	"saints": "Processional", "the_lull": "Nocturne in E Flat", "nobody_blues": "Study for No One",
}
const TILT := -0.2
const LINE := 0.062

var _title: Label3D
var _under: Label3D
var _lines: Dictionary[String, Label3D] = {}
var _handles: Dictionary[String, Interactable] = {}
var _stop: Interactable
var _hiding := false


func _ready() -> void:
	var card := pivot(Vector3(0, 1.06, 0.03))
	card.rotation.x = TILT
	rounded(Vector3(0.5, 0.64, 0.012), 0.004, Vector3(0, 0, -0.007), "#18203f r0.5", card)
	box(Vector3(0.46, 0.6, 0.002), Vector3(0, 0, 0.0005), "#e6dabd r0.8 g0.12", card)
	_title = words("TONIGHT", 0.062, Vector3(0, 0.24, 0.002), Color("18203f"), "deco", card)
	_under = words("", 0.022, Vector3(0, 0.187, 0.002), Color("a8402c"), "serif_italic", card)
	for i: int in LullTunes.ORDER.size():
		var tune := LullTunes.ORDER[i]
		var y := 0.125 - i * LINE
		_lines[tune] = words("", 0.03, Vector3(-0.2, y, 0.002), Color("20263c"), "serif_bold", card)
		_lines[tune].horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		box(Vector3(0.42, 0.0012, 0.001), Vector3(0, y - LINE / 2.0, 0.0015), "#b9a98a r0.9", card)
		_handles[tune] = handle("", Vector3(0.48, LINE - 0.002, 0.03), Vector3(0, y, 0.01), func(_by: Player) -> void: _call(tune), card)
	words("C. Vane", 0.036, Vector3(0.13, -0.265, 0.002), Color("5d6a86"), "hand", card)
	_stop = handle("Stop the band", Vector3(0.2, 0.05, 0.03), Vector3(-0.12, -0.262, 0.012), func(_by: Player) -> void: LullBand.of(self).stop(), card)
	rounded(Vector3(0.19, 0.036, 0.006), 0.002, Vector3(-0.12, -0.262, 0.003), "#a8402c r0.6", card)
	words("ENOUGH", 0.022, Vector3(-0.12, -0.262, 0.0068), Color("efe4cc"), "deco", card)
	# The sign, hung over the front on a string.
	var sign_ := pivot(Vector3(0, 0.52, 0.075))
	rounded(Vector3(0.42, 0.2, 0.012), 0.004, Vector3.ZERO, "#e6dabd r0.7", sign_)
	box(Vector3(0.396, 0.176, 0.001), Vector3(0, 0, 0.006), "#18203f r0.6", sign_)
	words("Back in", 0.052, Vector3(-0.045, 0.044, 0.0072), Color("f0c8a0"), "script", sign_)
	words("TEN MINUTES", 0.05, Vector3(0, -0.034, 0.0072), Color("e6dabd"), "deco", sign_)
	for side: float in [-1.0, 1.0]:
		tube([Vector3(side * 0.18, 0.09, 0), Vector3(side * 0.02, 0.22, -0.03)], 0.0012, "#c9b48a r0.9", sign_)
	FloorManager.when_complete(_listen)
	_write()


func _listen() -> void:
	var band := LullBand.of(self)
	if band != null:
		band.started.connect(func(_tune: String) -> void: _write())
		band.ended.connect(func(_tune: String) -> void: _write())
	var club := Lull.of(self)
	if club != null:
		club.raided.connect(_on_raided)
		_on_raided(club.hiding)


func _on_raided(hiding: bool) -> void:
	_hiding = hiding
	_write()


func _call(tune: String) -> void:
	var band := LullBand.of(self)
	if band == null:
		return
	if band.playing and band.tune == tune and not band.alone:
		band.stop()
		return
	sound("bowling_dial_click", Vector3(0, 1.1, 0), -8.0)
	band.count_in(tune)


func _write() -> void:
	var band := LullBand.of(self)
	var on := band != null and band.playing
	_title.text = "PROGRAM" if _hiding else "TONIGHT"
	_under.text = "Readings, with music" if _hiding else "Every seat in the band is open"
	for tune: String in _lines:
		var name_ := HIDDEN[tune] if _hiding else String(LullTunes.of(tune).title)
		var now := on and band.tune == tune
		_lines[tune].text = name_
		_lines[tune].pixel_size = minf(0.03 / 64.0, 0.41 / maxf(Lettering.font("serif_bold").get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x, 1.0))
		_lines[tune].modulate = Color("a8402c") if now else Color("20263c")
		_handles[tune].prompt = "Stop the band" if now and not band.alone else "Call \"%s\"" % name_
	_stop.enabled = on
	_stop.collision_layer = 2 if on else 0
