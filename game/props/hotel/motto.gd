class_name HotelMotto
extends HotelStory
## A framed sampler. In 2504 it is stitched the other way round.

@export_multiline var saying := "A HOME\nAWAY FROM\nHOME"
@export var backward := false


func _ready() -> void:
	var home := pivot(Vector3(0, 0, 0.026))
	var label := words(saying, 0.052, Vector3.ZERO, Color("7a2a2c"), "deco", home)
	label.line_spacing = 2
	for side: float in [-1.0, 1.0]:
		words("* * * * *", 0.04, Vector3(0, side * 0.125, 0), Color("2f5a50"), "typed", home)
	if backward:
		home.scale.x = -1.0
	handle("Look at the sampler", Vector3(0.5, 0.38, 0.05), Vector3(0, 0, 0.02), func(_by: Player) -> void:
		Captions.say(self, "Cross stitch. It was made from the back." if backward else "Cross stitch. One stitch in the last word is red wool, still attached to the needle."))
