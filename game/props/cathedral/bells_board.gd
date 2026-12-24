class_name CathedralBellsBoard
extends Prop
## A painted peal board on the wall: black, with gilt letters. The origin is its middle, and
## it faces +Z. The one that stops at 5,039 gets a line more after the last change is rung,
## while nobody is looking.

@export var lines: Array = [] ## [words, height, gap under it], from the top
@export var wide := 1.1
@export var tall := 1.0
@export var one_short := false

const GOLD := Color("d2a550")

var _added: Label3D


func _ready() -> void:
	var y := tall / 2.0 - 0.10
	for line: Array in lines:
		var letters := float(line[1])
		var label := words(str(line[0]), letters, Vector3(0, y - letters / 2.0, 0.032), GOLD, "serif_bold" if letters > 0.04 else "serif")
		label.visibility_range_end = 16.0
		y -= letters + float(line[2])
	var look := station("Read the board", "", Vector3(wide, tall, 0.08), Vector3.ZERO, Vector3(0, 0.0, 1.05), Vector3.ZERO)
	look.field_of_view = 62.0
	if one_short:
		_added = words("Completed later: 5,040 changes", 0.036, Vector3(0, -tall / 2.0 + 0.075, 0.032), Color("eccb7c"), "serif_italic")
		_added.hide()
		FloorManager.when_complete(_listen)


func _listen() -> void:
	var here := Cathedral.of(self)
	if here == null:
		return
	here.restored.connect(_look_again)
	here.news.connect(func(what: StringName, _about: Dictionary) -> void:
		if what == &"bells_home":
			here.when_unseen(self, Vector3.ZERO, _look_again))
	_look_again()


func _look_again() -> void:
	_added.visible = Cathedral.of(self).memory.get("bells_home", false)
