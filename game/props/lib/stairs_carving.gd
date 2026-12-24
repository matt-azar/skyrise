extends Prop
## Words cut into the stone. The origin is their middle, on the wall.

@export var words_on_it := ""
@export var tall := 0.12


func _ready() -> void:
	var cut := words(words_on_it, tall, Vector3(0, 0, 0.004), Color("5e5139"), "serif_bold")
	var edge := words(words_on_it, tall, Vector3(0.004, -0.005, 0.003), Color("efe6cc"), "serif_bold") # Light on the lower lip of the cut
	cut.render_priority = 1
	edge.visibility_range_end = 8.0
	cut.visibility_range_end = 26.0
