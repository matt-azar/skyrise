extends MoonSuitsProp
## The station's name, over the way out.


func _ready() -> void:
	var name_words := words("STILLWATER STATION", 0.21, Vector3(0.2, 0.275, 0.05), Color("38463e"), "sign")
	name_words.outline_size = 0
	sign_words("The Moon    Est. 1966", 0.052, Vector3(0.2, 0.132, 0.05), Color("4f6256"), "sign_light")
