extends Prop
## One trough of a record shop's browser. A and D flip through the sleeves and
## Space takes the one that is showing. Whatever is out leaves a gap, and what
## is lost is back in its place on the next visit.

const BINS := &"radio_record_bins"
const LEAN := deg_to_rad(-13.0)
const OVER := deg_to_rad(61.0)
const HINGE := Vector3(0, 0.705, 0.03)
const NOT_YET: Array[Dictionary] = [
	{"title": "untitled", "colors": ["#ebe5d6", "#4a463e", "#ebe5d6"], "art": "blank", "says": "A sleeve with nothing in it. It is not for a record yet."},
	{"title": "for later", "colors": ["#e4ddcb", "#4a463e", "#ebe5d6"], "art": "blank", "says": "Empty. Somebody has kept it very clean."},
	{"title": "you know this one", "colors": ["#ece8dd", "#4a463e", "#ebe5d6"], "art": "blank", "says": "It is empty, and slightly warm."},
]

## lp_1, lp_2, shellac or later.
@export var section := "lp_1"

var slugs: Array[String] = []
var current := 0

var _station: PropStation
var _cards: Array[Node3D] = []
var _shown := 0.0
var _busy := false


## Files a record in the bin where it belongs.
static func send_home(from: Node, slug: String) -> void:
	from.get_tree().call_group(BINS, &"file", slug)


## Takes a record out of whatever bin it is in. True if one had it.
static func pull(from: Node, slug: String) -> bool:
	for bin: Node in from.get_tree().get_nodes_in_group(BINS):
		if bin.call(&"remove", slug):
			return true
	return false


func _ready() -> void:
	add_to_group(BINS)
	set_process(false)
	var names: Dictionary = {"lp_1": "LONG PLAYING  A-K", "lp_2": "LONG PLAYING  L-Z", "shellac": "SEVENTY-EIGHTS", "later": "COMING SOON"}
	words(names[section], 0.034, Vector3(0, 1.283, -0.279), Color("f2e4c4"), "round")
	_station = station("", "", Vector3(0.44, 0.56, 0.6), Vector3(0, 0.94, 0), Vector3(0, 1.62, 0.66), Vector3(0, 0.875, -0.01))
	_station.field_of_view = 48.0
	_station.prompt = "Flip through " + ("the sleeves" if section == "later" else "the records")
	_station.began.connect(_begin)
	_station.pressed.connect(_on_pressed)
	# Decks and desks get back what they remember first.
	for i: int in 3:
		await FloorManager.completed(self)
	if section == "later":
		for blank: Dictionary in NOT_YET:
			_cards.append(_blank_sleeve(blank))
			slugs.append("")
	else:
		for slug: String in _belong():
			if not RadioRecord.is_out(self, slug):
				_insert(slug)
	_settle()


## Every record whose place is here, in order.
func _belong() -> Array[String]:
	var records := RadioRecord.all().filter(func(record: Dictionary) -> bool:
		return (int(record.speed) == 78) == (section == "shellac"))
	records.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _filed_as(a) < _filed_as(b))
	if section != "shellac":
		var half := ceili(records.size() / 2.0)
		records = records.slice(0, half) if section == "lp_1" else records.slice(half)
	var found: Array[String] = []
	for record: Dictionary in records:
		found.append(record.slug)
	return found


static func _filed_as(record: Dictionary) -> String:
	return String(record.title).trim_prefix("The ").trim_prefix("A ").to_lower()


## Called on every bin. Only the right one takes it.
func file(slug: String) -> void:
	if section == "later" or slug in slugs or slug not in _belong():
		return
	_insert(slug)
	_settle()


func remove(slug: String) -> bool:
	var at := slugs.find(slug) if not slug.is_empty() else -1
	if at < 0:
		return false
	_cards[at].queue_free()
	_cards.remove_at(at)
	slugs.remove_at(at)
	current = clampi(current, 0, maxi(slugs.size() - 1, 0))
	_settle()
	return true


func _insert(slug: String) -> void:
	var order := _belong()
	var at := 0
	while at < slugs.size() and order.find(slugs[at]) < order.find(slug):
		at += 1
	var card := RadioRecord.sleeve(slug)
	add_child(card)
	slugs.insert(at, slug)
	_cards.insert(at, card)


func _blank_sleeve(blank: Dictionary) -> Node3D:
	var card := pivot(Vector3.ZERO)
	box(Vector3(RadioRecord.LP, RadioRecord.LP, 0.004), Vector3(0, RadioRecord.LP / 2.0, 0), "%s r0.9" % blank.colors[0], card)
	var sheet := SleeveArt.page_of(blank, SleeveArt.Face.FRONT, 384)
	card.add_child(sheet)
	var material := StandardMaterial3D.new()
	material.roughness = 0.8
	material.albedo_texture = sheet.get_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * RadioRecord.LP
	quad.material = material
	part(quad, Vector3(0, RadioRecord.LP / 2.0, 0.0022), card)
	return card


func _begin() -> void:
	var carried := RadioRecord.slug_of(Hands.carried(self))
	if not carried.is_empty():
		Hands.of(_station.player).discard()
		send_home.call_deferred(self, carried)
		sound("radio_lib_sleeve", HINGE, -8.0)
		Captions.say(self, "Filed: " + String(RadioRecord.find(carried).get("title", "a record")) + ".", 2.0)
		if carried in _belong():
			_show_filed.call_deferred(carried)
	_busy = false
	_tell()


func _show_filed(slug: String) -> void:
	current = maxi(slugs.find(slug), 0)
	set_process(true)
	_tell()


func _tell() -> void:
	if slugs.is_empty():
		_station.say_hint("Every sleeve here is out")
		return
	var flip := "[A] [D]  Flip     " if slugs.size() > 1 else ""
	if section == "later":
		_station.say_hint(flip + "[Space]  Look inside")
		return
	var record := RadioRecord.find(slugs[current])
	_station.say_hint("%s,  %s, %d          %s[Space]  Take it" % [record.title, record.artist, int(record.year), flip])


func _on_pressed(event: InputEvent) -> void:
	if _busy or slugs.is_empty():
		return
	if event.is_action_pressed(&"right"):
		_flip(1)
	elif event.is_action_pressed(&"left"):
		_flip(-1)
	elif event.is_action_pressed(&"fire") and not event.is_echo() and _station.is_held():
		if section == "later":
			sound("radio_lib_sleeve", HINGE, -12.0)
			Captions.say(self, NOT_YET[current].says)
		else:
			_take()


func _flip(way: int) -> void:
	var next := clampi(current + way, 0, slugs.size() - 1)
	if next == current:
		return
	current = next
	sound("radio_lib_flip", HINGE, -9.0, randf_range(0.9, 1.12))
	set_process(true)
	_tell()


func _take() -> void:
	_busy = true
	var slug := slugs[current]
	var card := _cards[current]
	_shown = current
	_pose()
	set_process(false)
	sound("radio_lib_sleeve", HINGE, -6.0)
	var lift := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	lift.tween_property(card, "position", card.position + Vector3(0, 0.3, 0.12), 0.32)
	await lift.finished
	_busy = false
	remove(slug)
	var player := _station.player
	if player == null: # They walked away from it.
		file(slug)
		return
	_station.leave()
	Hands.of(player).take(RadioRecord.held(slug))
	fact("radio.record_taken")


func _process(delta: float) -> void:
	_shown = lerpf(_shown, current, 1.0 - exp(-9.0 * delta))
	if absf(_shown - current) < 0.002:
		_shown = current
		set_process(false)
	_pose()


func _settle() -> void:
	_shown = current
	_pose()


## Sleeves behind the one showing lean back, and those before it lie over the front.
func _pose() -> void:
	for i: int in _cards.size():
		var away := i - _shown
		var over := smoothstep(0.0, 1.0, clampf(-away, 0.0, 1.0))
		var card := _cards[i]
		card.position = HINGE + Vector3(0, sin(over * PI) * 0.035, -away * 0.011 if away > 0.0 else minf(-away, 5.0) * 0.007)
		card.position.y += maxf(-away - 1.0, 0.0) * -0.002
		card.rotation.x = lerpf(LEAN - clampf(away, 0.0, 3.0) * 0.012, OVER + clampf(-away - 1.0, 0.0, 6.0) * -0.03, over)
