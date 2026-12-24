class_name PenthouseLogbook
extends Document
## The book beside the telescope: the count of lit windows on every night, and
## the things worth finding, ticked off once the telescope has found them.

const LATEST := 5 # The newest counts that still fit on the page.


func _ready() -> void:
	super()
	data = data.duplicate(true)
	refresh()


func use(by: Player) -> void:
	refresh()
	super(by)
	if player != null:
		hint = "[A] [D]  Turn pages   " + ("[Space]  Write down tonight's count   " if waiting() > 0 else "") + "[Esc]  Put down"
		player.hint_changed.emit(hint)


## Lights counted through the telescope and not yet written down.
func waiting() -> int:
	return int(Facts.value(PenthouseModelKit.TALLY, 0))


func write_down() -> void:
	if waiting() <= 0:
		return
	var counts := (Facts.value(PenthouseModelKit.COUNTS, []) as Array).duplicate()
	counts.append(waiting())
	Facts.put(PenthouseModelKit.COUNTS, counts)
	Facts.put(PenthouseModelKit.TALLY, 0)
	Sounds.play(self, "penthouse_pencil", Vector3.ZERO, -4.0)
	page = 2
	refresh()


func _station_input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action_pressed(&"fire") and not event.is_action_pressed(&"interact"):
		write_down()
		return
	super(event)


## Fills in the pages that change.
func refresh() -> void:
	var fresh := (Document.find(text).pages as Array).duplicate(true)
	var counts: Array = Facts.value(PenthouseModelKit.COUNTS, [])
	for count: Variant in counts.slice(-LATEST):
		(fresh[2] as Array).append({"hand": "%s.   (another hand)" % _with_commas(int(count)), "color": "7a2a22", "points": 46})
	if waiting() > 0:
		(fresh[2] as Array).append({"small": "Tonight, not yet written:  %d" % waiting()})
	var seen := PenthouseModelKit.seen()
	for i: int in PenthouseSights.LIST.size():
		var sight := PenthouseSights.LIST[i]
		var is_seen: bool = sight.id in seen
		var words: String = sight.said if is_seen else sight.hint
		(fresh[3 + i / 6] as Array).append({"hand": ("X   " if is_seen else "__   ") + words, "color": "7a5a4a" if is_seen else "25356b", "points": 42})
	if seen.size() == PenthouseSights.LIST.size():
		(fresh[5] as Array).append_array([{"gap": 20}, {"hand": "All twelve. Then you look the way I look.\n\nWe have been keeping a chair for you.", "points": 50}])
	data.pages = fresh
	_draw_page()


static func _with_commas(number: int) -> String:
	return "%d,%03d" % [number / 1000, number % 1000] if number >= 1000 else str(number)
