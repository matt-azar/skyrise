extends Prop
## The paper table by the press. Once the title is printed the rest of the book's
## sheets are here, under a cloth, and seem to print themselves.

var _pile: MeshInstance3D
var _cloth: MeshInstance3D
var _tap: Interactable


func _ready() -> void:
	_pile = box(Vector3(0.3, 0.1, 0.42), Vector3(-0.14, 0.97, 0), LibBinderyBook.PAPER)
	_cloth = rounded(Vector3(0.36, 0.13, 0.48), 0.03, Vector3(-0.14, 0.985, 0), "#b9b2a0 r1")
	_tap = handle("Look at the paper", Vector3(0.52, 0.34, 0.44), Vector3(-0.14, 0.88, 0), _look)
	var library := Lanthorn.of(self)
	if library != null:
		library.restored.connect(_show)
		library.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"bindery":
				_show())
	_show()


func _busy() -> bool:
	return LibBinderyJob.stage(self) == 3


func _show() -> void:
	_pile.visible = _busy()
	_cloth.visible = _busy()
	_tap.prompt = "Lift the cloth" if _busy() else "Look at the paper"


func _look(_player: Player) -> void:
	if not _busy():
		Captions.say(self, "Rag paper, made by hand. It takes ink the way people take gossip.", 3.0)
		return
	sound("lib_bindery_sheet", Vector3(0, 1, 0), -8.0)
	Captions.say(self, "Your pages, every one, and the ink still wet. You put the cloth back.", 3.5)
	var tween := create_tween()
	tween.tween_property(_cloth, "position:y", 1.08, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(_cloth, "position:y", 0.985, 0.4).set_trans(Tween.TRANS_SINE)
