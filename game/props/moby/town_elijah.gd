class_name MobyTownElijah
extends Prop
## A tarred board behind the horse trough, with a chalk hand on it that points at the ship, and a
## voice with questions. Afterwards there are new tracks in the snow: see MobyTownSnow.

const KEY := "town_elijah"

var station_here: PropStation
var talk: MobyTownTalk


func _ready() -> void:
	part(MobyTownPrint.sheet("finger_hand", 0.98), Vector3(0.05, 1.4, 0.017))
	var asks := words("Have ye shipped\nin that ship?", 0.085, Vector3(0, 1.72, 0.018), Color("b9bbb2"), "hand")
	asks.line_spacing = -8.0
	station_here = station("Answer the voice", "[1] [2]  Answer      [E]  Go on      [Esc]  Walk away", Vector3(1.4, 0.7, 0.08), Vector3(0, 1.47, 0.02), Vector3(0.0, 1.62, 1.45), Vector3(0.02, 1.47, 0))
	station_here.field_of_view = 55.0
	var voice := Voice.add_to(self, Vector3(0.3, 1.6, 0.9), 0.0)
	talk = MobyTownTalk.open(self, "elijah", station_here, {"elijah": voice})
	station_here.began.connect(_begin)
	talk.ended.connect(_end)
	Blocks.light_from_probes(self)


func _begin() -> void:
	var ship := Pequod.of(self)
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
	station_here.leave()
