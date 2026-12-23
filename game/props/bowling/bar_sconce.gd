extends BarLight
## A brass cone on the wall that lights the ceiling. The origin is on the wall, behind the lamp.

var _handle: Interactable


func _ready() -> void:
	var upper := part(Shapes.lathe(PackedVector2Array([Vector2(0.066, 0), Vector2(0, 0.0)]), null, 24), Vector3(0, 0.172, 0.08))
	upper.material_override = bulb(Color("ffcf90"), 2.2)
	var lower := part(Shapes.lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.05, 0)]), null, 24), Vector3(0, -0.126, 0.08))
	lower.material_override = bulbs[0]
	var light := lamp(Vector3(0, 0.3, 0.22), WARM, 0.7, 2.6)
	light.distance_fade_begin = 14.0
	lights.append(light)
	_handle = handle("", Vector3(0.18, 0.36, 0.18), Vector3(0, 0.02, 0.08), func(_player: Player) -> void:
		sound("click", Vector3.ZERO, -12.0)
		switch(not on))
	set_up()


func switch(now: bool) -> void:
	super(now)
	_handle.prompt = "Turn off the light" if now else "Turn on the light"
