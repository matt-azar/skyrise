extends Node
## Run by scripts/city.


func _ready() -> void:
	var started := Time.get_ticks_msec()
	CityBuilder.new().build()
	print("city built in %.1f s" % ((Time.get_ticks_msec() - started) / 1000.0))
	get_tree().quit()
