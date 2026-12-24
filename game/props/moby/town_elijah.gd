class_name MobyTownElijah
extends Prop
## A tarred board behind the horse trough, with a chalk hand on it that points at the ship, and a
## voice with questions. Afterwards somebody's tracks lead off after the player: see MobyTownSnow.

const KEY := "town_elijah"

var station_here: PropStation
var talk: MobyTownTalk

var _asks: Label3D


func _ready() -> void:
	part(MobyTownPrint.sheet("finger_hand", 0.98), Vector3(0.05, 1.4, 0.017))
	_asks = words("", 0.062, Vector3(0, 1.72, 0.018), Color("b9bbb2"), "hand")
	_asks.line_spacing = -8.0
	station_here = station("Answer the voice", "[1] [2]  Answer      [E]  Go on      [Esc]  Walk away", Vector3(1.4, 0.7, 0.08), Vector3(0, 1.47, 0.02), Vector3(0.0, 1.62, 1.45), Vector3(0.02, 1.47, 0))
	station_here.field_of_view = 55.0
	var voice := Voice.add_to(self, Vector3(0.3, 1.6, 0.9), 0.0)
	talk = MobyTownTalk.open(self, "elijah", station_here, {"elijah": voice})
	station_here.began.connect(_begin)
	talk.ended.connect(_end)
	_write("Have ye shipped\nin that ship?")
	var ship := Pequod.of(self)
	if ship != null:
		ship.restored.connect(func() -> void: _write("See if you can find ’em now" if ship.memory.has(KEY) else "Have ye shipped\nin that ship?"))
	Blocks.light_from_probes(self)


func _begin() -> void:
	var ship := Pequod.of(self)
	sound("moby_town_chalk", Vector3(0, 1.5, 0.1), -8.0)
	if ship != null and ship.memory.has(KEY):
		talk.go("again")
	elif ship != null and ship.has_logged("articles"):
		talk.go("start")
	else:
		talk.go("early")


func _end() -> void:
	var ship := Pequod.of(self)
	if ship != null and ship.has_logged("articles"): # Until then he has more to ask.
		ship.memory[KEY] = true
		sound("moby_town_chalk", Vector3(0, 1.5, 0.1), -8.0, 1.1)
		_write("See if you can find ’em now")
	station_here.leave()


func _write(text: String) -> void:
	_asks.text = text
	_asks.position.y = 1.735 if "\n" in text else 1.76
