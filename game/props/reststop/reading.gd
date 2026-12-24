extends Prop
## Puts a RestStopPaper on a floor. In floor data, `set` its `text`.

@export var text := ""
@export var standing := false
@export var fixed := false


func _ready() -> void:
	var paper := RestStopPaper.new()
	paper.name = "Paper"
	paper.text = text
	paper.lying = not standing
	paper.fixed = fixed
	add_child(paper)
