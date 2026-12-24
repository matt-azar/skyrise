class_name HauntedTomb
extends Prop
## A wall tomb. It says whose it is, and a hand on the lid says what they want.
## Lay a lily here, or find one once its spirit is at rest.

const WORDS := "res://data/haunted_under.json"
const GILT := Color("c2a05a")

## A spirit in data/haunted.json, "visitor" or "blank".
@export var who := "pip"
## Where the words begin, and how tall the name is.
@export var words_at := Vector3(0, 1.58, 0.128)
@export var letter := 0.1
@export var wide := 1.24
## Where lilies lie, and where a hand goes.
@export var lid := Vector3(0, 0.83, 0.5)

var has_lily := false

var _flower: Node3D
var _rest: Label3D
var _hand: Interactable
var _name: Label3D

static var _words: Dictionary = {}


static func written() -> Dictionary:
	if _words.is_empty():
		_words = Building.read_json(WORDS)
	return _words


func _ready() -> void:
	remember()
	_carve()
	_flower = HauntedUnder.lily(self, lid + Vector3(0.1, 0.0, 0.08), 0.5)
	_hand = handle("", Vector3(1.5, 0.3, 0.7), lid - Vector3(0, 0.08, 0), _on_touched)
	_tend()
	FloorManager.when_complete(_listen)


func _process(_delta: float) -> void:
	_hand.prompt = "Lay the lily here" if not has_lily and Hands.has(self, HauntedUnder.LILY) else "Rest a hand on the stone"


func capture() -> Variant:
	return has_lily


func restore(state: Variant) -> void:
	has_lily = bool(state)
	_tend()


func _carve() -> void:
	var facts := HauntedHouse.spirit(who)
	var own: Dictionary = written().tombs.get(who, {})
	_name = _line(own.get("name", facts.get("name", "")), letter, words_at, "serif_bold")
	var years := _line(own.get("years", facts.get("years", "")), letter * 0.62, words_at - Vector3(0, letter * 1.35, 0), "serif")
	if who == "visitor":
		var now := Time.get_date_dict_from_system()
		var months: Array = written().months
		years.text = "%s %d" % [months[int(now.month) - 1], now.day]
	_line(own.get("epitaph", ""), letter * 0.55, words_at - Vector3(0, letter * 2.45, 0), "serif")
	_rest = _line("AT REST", letter * 0.5, words_at - Vector3(0, letter * 4.6, 0), "serif_bold")


func _line(text: String, height: float, at: Vector3, font: String) -> Label3D:
	var made := words(text, height, at, GILT, font)
	made.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.width = wide / made.pixel_size
	made.shaded = true
	return made


func _listen() -> void:
	var house := HauntedHouse.of(self)
	if house == null:
		return
	house.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what in [&"rested", &"wake"]:
			_tend())
	if not house.is_restored:
		await house.restored
	_tend()


func _tend() -> void:
	var house := HauntedHouse.of(self)
	var rested := house != null and house.is_rested(who)
	_flower.visible = has_lily or rested
	_rest.visible = rested


func _on_touched(player: Player) -> void:
	if not has_lily and Hands.has(self, HauntedUnder.LILY):
		Hands.of(player).discard()
		has_lily = true
		_tend()
		sound("page", lid, -10.0, 0.7)
		var house := HauntedHouse.of(self)
		if house != null:
			house.gutter(global_position, 5.0, 2.0)
		Captions.say(self, String(written().thanks))
		fact("haunted_lily")
		return
	var facts := HauntedHouse.spirit(who)
	var asleep := _rest.visible
	if facts.is_empty():
		Captions.say(self, String(written().tombs[who].touch))
	elif asleep:
		Captions.say(self, "Warm. " + String(facts.goodbye))
	else:
		sound("haunted_under_lid_knock", lid, -12.0, 0.9)
		Captions.say(self, "Cold, and then a knock from inside. Someone wants something: " + String(facts.wants).trim_suffix(".").to_lower() + ".")
