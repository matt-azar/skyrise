class_name HospitalFrontCards
extends Prop
## A rack of get-well cards. Choose one, choose who it is for, and choose what to
## write. It goes on the bouquet, if there is one, or along by itself.

signal chosen(pick: int)

const PAGE := 3 ## Patients offered at a time.

var _station: PropStation
var _visit := 0


func _ready() -> void:
	var made := BowlingAssembly.new()
	var cards: Array = HospitalFront.data().cards
	for i: int in 9:
		var design: Dictionary = cards[(i * 3 + i / 3) % 4]
		var row := i / 3
		var at := Vector3(-0.135 + (i % 3) * 0.135, 0.15 + row * 0.035, 0.036 - row * 0.075)
		var basis := Vector3(-16, 0, [-1.5, 0.8, 1.2][i % 3])
		made.rounded(Vector3(0.1, 0.14, 0.003), 0.001, at, HospitalFront.PAPER, basis)
		made.rounded(Vector3(0.088, 0.128, 0.0034), 0.001, at, String(design.color) + " r0.7", basis)
		var words := String(design.front).split(" ")
		for line: int in words.size():
			made.text(words[line], 0.017, at + Basis(Vector3.RIGHT, deg_to_rad(-16)) * Vector3(0, 0.043 - line * 0.019, 0.0028), "#2b1d12 r0.7" if design.color == "#b58a3e" else "#f0ead6 r0.7", "serif_bold", Vector3(-16, 0, 0))
	part(made.build(), Vector3.ZERO)
	_station = station("Choose a card", "[1] - [4]  Choose      [Esc]  Never mind", Vector3(0.44, 0.34, 0.24), Vector3(0, 0.17, 0), Vector3(0, 0.5, 0.52), Vector3(0, 0.12, 0))
	_station.began.connect(_run)
	_station.finished.connect(func() -> void:
		_visit += 1
		Captions.hush(self))
	_station.pressed.connect(func(event: InputEvent) -> void:
		var pick := Captions.picked(event)
		if pick >= 0:
			chosen.emit(pick))


func _run() -> void:
	_visit += 1
	var visit := _visit
	var data := HospitalFront.data()
	var fronts: Array = (data.cards as Array).map(func(card: Dictionary) -> String: return "%s, %s" % [String(card.front).left(1) + String(card.front).substr(1).to_lower(), card.under])
	var design := await _ask("Which card?", fronts)
	if visit != _visit:
		return
	var ids := Hospital.data().patients.keys() as Array
	var from := 0
	var to := ""
	while to.is_empty():
		var some := ids.slice(from, from + PAGE)
		var names: Array = some.map(func(id: String) -> String: return "%s, bed %d" % [Hospital.patient(id).name, int(Hospital.patient(id).bed)])
		var pick := await _ask("Who is it for?", names + ["Somebody else"])
		if visit != _visit:
			return
		if pick < some.size():
			to = some[pick]
		else:
			from = from + PAGE if from + PAGE < ids.size() else 0
	var words := await _ask("And what would you like to say?", data.messages)
	if visit != _visit:
		return
	Captions.offer(self, [])
	sound("pen_scratch", Vector3(0, 0.1, 0.1), -8.0)
	var player := _station.player
	await get_tree().create_timer(0.9, false).timeout
	if visit != _visit:
		return
	_station.leave()
	write(player, to, design, words)


## Asks until one of the answers is picked, or the visit is over.
func _ask(question: String, answers: Array) -> int:
	Captions.say(self, ("\n" if answers.size() > 3 else "") + question, 120.0) # Below the answers.
	Captions.offer(self, answers)
	var visit := _visit
	while true:
		var pick: int = await chosen
		if visit != _visit:
			return 0
		if pick < answers.size():
			sound("page", Vector3(0, 0.1, 0), -14.0, 1.2)
			return pick
	return 0


func write(player: Player, to: String, design: int, message: int) -> void:
	var card := {"to": to, "design": design, "words": message}
	var held := Hands.of(player).item
	var name := String(Hospital.patient(to).get("name", ""))
	if held != null and held.id == HospitalFrontBouquet.ID:
		held.data.card = card
		HospitalFrontBouquet.refresh(held)
		Captions.say(self, "It goes in among the flowers. To %s." % name)
		return
	Hands.of(player).take(make(card))
	Captions.say(self, "Signed. To %s." % name)


## A card by itself, with the id "hospital_front_card:<patient>".
static func make(card: Dictionary) -> Held:
	var data := HospitalFront.data()
	var design: Dictionary = data.cards[int(card.design)]
	var name := String(Hospital.patient(card.to).get("name", ""))
	var sheet := {"name": "get-well card", "style": "letter", "paper": "f0ead6", "accent": String(design.color).trim_prefix("#"), "size": [0.13, 0.18], "pages": [
		[{"gap": 220}, {"title": design.front, "center": true, "points": 92}, {"line": true}, {"text": design.under, "center": true, "points": 44}],
		[{"gap": 90}, {"hand": "To " + name, "points": 64}, {"gap": 20}, {"hand": data.messages[int(card.words)], "points": 62}, {"gap": 20}, {"hand": "A visitor", "points": 64}]]}
	var held := HospitalFront.paper("hospital_front_card:" + String(card.to), sheet)
	held.data["card"] = card
	return held
