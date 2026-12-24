class_name AirportMailboxes
extends Prop
## Pigeonholes for the flight crews, with a name under each. The words are in
## data/airport/mail.json.

const MAIL := "res://data/airport/mail.json"
const COLUMNS := 4
const HOLE := Vector2(0.36, 0.2)


func _ready() -> void:
	var boxes: Array = Building.read_json(MAIL).boxes
	var rows := ceili(boxes.size() / float(COLUMNS))
	var wide := COLUMNS * HOLE.x
	var tall := rows * HOLE.y
	var weld := Office80Weld.new()
	var wood := "#b9a888 r0.6"
	for i: int in COLUMNS + 1:
		weld.box(Vector3(0.016, tall + 0.016, 0.3), Vector3(-wide / 2.0 + i * HOLE.x, tall / 2.0, 0.15), wood)
	for i: int in rows + 1:
		weld.box(Vector3(wide, 0.016, 0.3), Vector3(0, i * HOLE.y, 0.15), wood)
	weld.box(Vector3(wide, tall, 0.01), Vector3(0, tall / 2.0, 0.005), "#8f8067 r0.7")
	for i: int in boxes.size():
		var about: Dictionary = boxes[i]
		var at := Vector3(-wide / 2.0 + (i % COLUMNS + 0.5) * HOLE.x, tall - (i / COLUMNS + 1) * HOLE.y, 0)
		weld.box(Vector3(0.2, 0.034, 0.003), at + Vector3(0, 0.0, 0.302), "#efeadb r0.7")
		words(about.name, 0.022, at + Vector3(0, 0.0, 0.3045), Color("26282b"), "typed").visibility_range_end = 5.0
		for sheet: int in int(about.get("papers", 0)):
			weld.box(Vector3(0.22, 0.0025, 0.27), at + Vector3(0.01 * (sheet % 3 - 1), 0.012 + sheet * 0.0045, 0.16), ["#efeadb r0.8", "#e2d9b8 r0.8", "#d5dde2 r0.8"][sheet % 3], Vector3(0, (sheet * 37 % 9 - 4) * 1.4, 0))
		handle("Look in %s's box" % String(about.name).capitalize() if about.name != "SPARE" else "Look in the spare box", Vector3(HOLE.x - 0.03, HOLE.y - 0.03, 0.06), at + Vector3(0, HOLE.y / 2.0, 0.29), func(_player: Player) -> void:
			sound("airport_paper", at + Vector3(0, 0.1, 0.2), -10.0)
			Captions.say(self, about.line, 2.4 + String(about.line).length() * 0.06))
	part(weld.done(), Vector3.ZERO)
