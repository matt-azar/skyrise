extends MuseumTypewriter
## The warden's typewriter, for the daily report. A finished page is filed, and
## the next time anyone reads the pile it has been stamped.

var _forms: Document


func _ready() -> void:
	super()
	_station.prompt = "Type the daily report"
	_station.hint = "Type     [Enter]  New line     [Tab]  File the report"
	_read.prompt = "Read the filed reports"


func take_out() -> void:
	var before := pages.size()
	super()
	if pages.size() > before or before == 20:
		sound("office80_stamp", _pile.position, -10.0)
		Captions.say(self, "Filed.")


func _read_page(player: Player) -> void:
	var form := Document.find("security_warden/typed_page")
	var filed: Array = []
	for i: int in pages.size():
		var words_typed: String = pages[i]
		filed.append([{"title": "Daily report"}, {"small": "Building Security.  Form 9.  No. %d" % (i + 1)}, {"line": true},
				{"text": words_typed, "points": 25}, {"gap": 6}, {"stamp": "NOTED", "color": "2f5f4a"},
				{"hand": ["Thank you. That was my evening too.   IVY", "I read this one twice.   IVY", "You left out the chair.   IVY"][i % 3], "color": "1f4a34"}])
	form["pages"] = filed
	_forms = Document.new()
	_forms.text = "security_warden/typed_page"
	_forms.position = _pile.position + Vector3(0, 0.05, 0)
	add_child(_forms)
	_forms.page = pages.size() - 1
	_forms._draw_page()
	var shown := _forms
	shown.finished.connect(func() -> void: get_tree().create_timer(0.5).timeout.connect(shown.queue_free))
	shown.use(player)
