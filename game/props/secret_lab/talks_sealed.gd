class_name LabTalksSealed
extends Prop
## Dr. Halasz's guess at how the interview would go, sealed before it began. It is
## always right.

const GUESSES: Dictionary[String, Dictionary] = {
	"name": {"0": "It says its name is long.", "1": "It would rather not say its name.", "2": "It asks the Colonel's name first. He tells it.", "silent": "Asked its name, it says nothing."},
	"arrive": {"0": "It says it came by elevator.", "1": "It says it was always here.", "2": "Asked how it came, it says, which time?", "silent": "It does not say how it came."},
	"tray": {"apple": "From the tray it takes the apple.", "duck": "From the tray it takes the duck. Dell will be hurt.", "key": "From the tray it takes the key.", "stone": "From the tray it takes the stone. Of course.",
		"photo": "From the tray it takes June's photograph.", "glove": "From the tray it takes the glove.", "silent": "It takes nothing from the tray."},
	"button": {"pressed": "It presses the button.", "left": "It leaves the button alone.", "early": "It presses the button before it is asked not to."},
	"hush": {"kept": "It manages ten seconds.", "broken": "It does not manage ten seconds."},
	"word": {"0": "Home: light.", "1": "Home: far.", "2": "Home: which one?", "silent": "Home: it has to think."},
	"stay": {"0": "It says it will stay.", "1": "It says it won't stay.", "2": "It says it will come back.", "silent": "Asked if it will stay, it is quiet. So am I."},
}

var opened := false

var _flap: Node3D
var _handle: Interactable


func _ready() -> void:
	remember()
	part(LabTalksKit.join([[LabTalksKit.box(Vector3(0.22, 0.004, 0.133), "#d9c79a r0.9"), Vector3(0, 0.002, 0)], [LabTalksKit.printed("sealed", 0.128), LabTalksKit.at(0, 0.0046, 0, Vector3(-PI / 2.0, 0, 0))]]), Vector3.ZERO)
	_flap = pivot(Vector3(0, 0.005, -0.066))
	part(LabTalksKit.join([[Shapes.prism(PackedVector2Array([Vector2(-0.11, 0), Vector2(0.11, 0), Vector2(0, -0.055)]), 0.0008, Blocks.material("#cdb988 r0.9")), LabTalksKit.at(0, 0, 0, Vector3(-PI / 2.0, 0, 0))],
		[LabTalksKit.lathe([[0, 0], [0.012, 0], [0.011, 0.003], [0, 0.004]], "#7a2a22 r0.4", 12), Vector3(0, 0.0005, 0.046)]]), Vector3.ZERO, _flap)
	_handle = handle("Open the envelope", Vector3(0.24, 0.07, 0.16), Vector3(0, 0.03, 0), _open)
	_show()


func capture() -> Variant:
	return opened


func restore(state: Variant) -> void:
	opened = bool(state)
	_show()


func _show() -> void:
	_flap.rotation.x = -2.7 if opened else 0.0
	_handle.prompt = "Read what was in the envelope" if opened else "Open the envelope"


func _open(player: Player) -> void:
	var interview := LabTalksInterview.of(self)
	if interview == null or not interview.done:
		sound("lab_talks_card", Vector3.ZERO, -8.0)
		Captions.say(self, "It says after the interview. You can wait.", 3.0)
		return
	if not opened:
		opened = true
		sound("lab_talks_wrapper", Vector3.ZERO, -10.0, 0.8)
		create_tween().tween_property(_flap, "rotation:x", -2.7, 0.35)
	_show()
	Hands.of(player).take(OfficePaper.make(sheet(interview.answers)))
	Captions.say(self, "Dated the week before.", 2.5)


## The page, made to fit what happened.
static func sheet(answers: Dictionary) -> Dictionary:
	var page: Array = [{"title": "What it will do", "points": 54}, {"small": "I. Halasz, October 26, 1962. Sealed.\nTo be opened after the interview."}, {"line": true}]
	for id: String in GUESSES:
		var key := String(answers.get(id, "silent")) if answers.get(id) is String else str(int(answers.get(id, 0)))
		if (GUESSES[id] as Dictionary).has(key):
			page.append({"text": GUESSES[id][key], "points": 34})
	page.append_array([{"gap": 8}, {"hand": "Then it opens this, to see.", "points": 50}])
	return {"name": "Halasz's guess", "style": "typed", "size": [0.21, 0.27], "pages": [page]}
