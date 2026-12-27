extends Prop
## An exhibit's plaque: something to read, and a numbered button for the audio guide.

## The words, in data/documents, such as "museum_ages/mammoth".
@export var text := ""
## The audio guide's stop number, or 0 for none.
@export var stop := 0
## Where the panel sits and how far back it leans.
@export var height := 0.0
@export var lean := 0.0

var _document: Document


func _ready() -> void:
	var panel := pivot(Vector3(0, height, 0.03))
	panel.rotation_degrees.x = -lean
	_document = Document.new()
	_document.name = "Document"
	_document.text = text
	_document.lying = false
	_document.fixed = true
	panel.add_child(_document)
	var shape := _document.size()
	var more := 0.1 if stop > 0 else 0.0 # The plate also holds the number.
	rounded(Vector3(shape.x + 0.03 + more, shape.y + 0.03, 0.02), 0.006, Vector3(more / 2.0, 0, -0.013), "museum_brass", panel)
	if height > 0.0: # It stands in the middle of its foot.
		panel.position.x -= more / 2.0
	if stop <= 0:
		return
	var badge := pivot(Vector3(shape.x / 2.0 + 0.07, 0, 0), panel)
	cylinder(0.042, 0.016, Vector3(0, 0, -0.006), "museum_brass", badge).rotation.x = PI / 2.0
	cylinder(0.035, 0.02, Vector3(0, 0, -0.005), "#16211d r0.4", badge).rotation.x = PI / 2.0
	words(str(stop), 0.034, Vector3(0, 0, 0.007), Color("e6dcc0"), "sign", badge)
	handle("Audio stop %d" % stop, Vector3(0.1, 0.12, 0.05), Vector3.ZERO, _listen, badge)


func _listen(_player: Player) -> void:
	var guide := MuseumGuide.find(self)
	if guide == null or not guide.worn:
		Captions.say(self, "Audio stop %d. The guides are at the front desk." % stop)
		return
	sound("click", Vector3(0, height, 0.05), -8.0)
	guide.play_stop(stop)
