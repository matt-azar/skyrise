extends Prop
## A music stand with a chart to read, leaning on its desk.

@export var text := ""


func _ready() -> void:
	var desk := pivot(Vector3(0, 1.075, 0.022))
	desk.rotation.x = -0.36
	var chart := Document.new()
	chart.name = "Document"
	chart.text = text
	chart.lying = false
	desk.add_child(chart)
