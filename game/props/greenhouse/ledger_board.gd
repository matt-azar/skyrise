class_name GreenhouseLedger
extends Prop
## The propagation ledger: a board with a place for every plant in every kind of
## light. A card appears by itself for each one that has flowered here.

const KEPT := &"ledger_grown"
const ACROSS := 0.148
const DOWN := 0.196
## The middle of the first card, top left.
const FIRST := Vector3(-0.476, 1.7, 0.036)
const CARD := Vector2(0.128, 0.176)
const INK := Color("2a2a34")

var _station: PropStation
var _cards: Dictionary[String, Node3D] = {}
var _garden: Garden
var _eye := Vector2.ZERO


## Notes that a plant has flowered. Returns true the first time.
static func record(from: Node, kind: String, form: String) -> bool:
	var garden := Garden.of(from)
	var grown: Dictionary = (garden.value(KEPT, {}) as Dictionary).duplicate()
	var key := kind + ":" + form
	if grown.has(key):
		return false
	grown[key] = garden.visits
	garden.put(KEPT, grown)
	return true


func _ready() -> void:
	_garden = Garden.of(self)
	_station = station("", "[W] [A] [S] [D]  Look along the cards", Vector3(1.4, 1.0, 0.06), Vector3(0, 1.43, 0.05), Vector3(0, 1.43, 0.8), Vector3(0, 1.43, 0))
	_station.field_of_view = 45.0
	_station.began.connect(_begin)
	_station.finished.connect(set_process.bind(false))
	set_process(false)
	_words("PROPAGATION LEDGER", 0.034, Vector3(0, 1.872, 0.034), Color("ece6d2"), "serif_bold")
	var column := 0
	for kind: String in GreenhouseBotany.KINDS:
		if kind != "nameless":
			_words(GreenhouseBotany.title(kind), 0.0125, Vector3(FIRST.x + column * ACROSS, 1.808, 0.034), Color("ece6d2"), "serif")
		column += 1
	for row: int in GreenhouseBotany.FORMS.size():
		_words(GreenhouseBotany.FORM_WORDS[GreenhouseBotany.FORMS[row]].replace(" ", "\n"), 0.0135, Vector3(-0.612, FIRST.y - row * DOWN, 0.034), Color("ece6d2"), "serif")
	_garden.changed.connect(func(key: StringName) -> void:
		if key == KEPT:
			_pin_up())
	_pin_up()


func count() -> int:
	return _cards.size()


func _begin() -> void:
	_eye = Vector2.ZERO
	set_process(true)
	if count() >= GreenhouseBotany.KINDS.size() * GreenhouseBotany.FORMS.size():
		Captions.say(self, "Every place is filled. Someone has added one more empty pin.")


func _process(delta: float) -> void:
	_eye = (_eye + _station.stick() * Vector2(1, -1) * delta * 0.55).clamp(Vector2(-0.42, -0.26), Vector2(0.42, 0.26))
	_station.aim(global_transform * Transform3D(Basis.IDENTITY, Vector3(_eye.x, 1.43 + _eye.y, 0.62)))


func _pin_up() -> void:
	var grown: Dictionary = _garden.value(KEPT, {})
	var kinds := GreenhouseBotany.KINDS.keys()
	for key: String in grown:
		var bits := key.split(":")
		if _cards.has(key) or not GreenhouseBotany.KINDS.has(bits[0]) or not bits[1] in GreenhouseBotany.FORMS:
			continue
		var place := FIRST + Vector3(kinds.find(bits[0]) * ACROSS, -GreenhouseBotany.FORMS.find(bits[1]) * DOWN, 0)
		_cards[key] = _card(bits[0], bits[1], int(grown[key]), place)
	var all := kinds.size() * GreenhouseBotany.FORMS.size()
	_station.prompt = "Read the ledger (%d of %d)" % [count(), all]


func _card(kind: String, form: String, visit: int, at: Vector3) -> Node3D:
	# Plants raised in the dark are drawn in white on dark card.
	var card := pivot(at)
	card.rotation.z = deg_to_rad(float((kind + form).hash() % 50) / 10.0 - 2.5)
	box(Vector3(CARD.x, CARD.y, 0.0012), Vector3.ZERO, "#f3ecd8 r0.9" if form != "off" else "#24343c r0.9", card)
	part(GreenhouseBotany.picture(kind, form, Vector2(0.106, 0.114)), Vector3(0, -0.04, 0.0012), card)
	ball(0.0042, Vector3(0, 0.081, 0.004), "#b8924a r0.3 m0.9", card)
	var named := kind != "nameless"
	var text := "%s\n%s, visit %d" % [GreenhouseBotany.title(kind) if named else "?", GreenhouseBotany.FORM_WORDS[form].to_lower(), visit]
	var label := words(text, 0.0135, Vector3(0, -0.063, 0.0016), INK if form != "off" else Color("dfe6e2"), "hand", card)
	label.line_spacing = -14.0
	label.shaded = true
	for piece: Node in card.get_children():
		(piece as GeometryInstance3D).visibility_range_end = 9.0
		(piece as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return card


func _words(text: String, height: float, at: Vector3, color: Color, font: String) -> Label3D:
	var label := words(text, height, at, color, font)
	label.shaded = true
	label.visibility_range_end = 9.0
	return label
