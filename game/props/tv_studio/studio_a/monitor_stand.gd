extends Prop
## A studio monitor on a rolling stand. Its switch works, and a button beside the
## weather one turns the map.

@export var source := "program"
@export var title := "PROGRAM"
@export var size := Vector2(0.8, 0.45)
@export var high := 1.45
## Standing in front of the news cameras, which look through it.
@export var unseen := false
@export var turns_map := false

var _screen: TvScreen
var _lamp: MeshInstance3D


func _ready() -> void:
	remember()
	var tall := size.y + 0.16
	rounded(Vector3(size.x + 0.2, tall, 0.34), 0.03, Vector3(0, high, -0.12), "#14213d r0.45")
	rounded(Vector3(size.x * 0.75, tall * 0.7, 0.2), 0.05, Vector3(0, high, -0.36), "#121316 r0.8")
	box(Vector3(size.x + 0.06, size.y + 0.05, 0.01), Vector3(0, high + 0.025, 0.052), "#0f1013 r0.2")
	_screen = TvScreen.make(StringName(source), size)
	_screen.position = Vector3(0, high + 0.025, 0.059)
	add_child(_screen)
	var foot := high - tall / 2.0 + 0.045
	words(title, 0.03, Vector3(-size.x / 2.0 + 0.02, foot, 0.053), Color("#d9cfb8"), "bold").horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	for i: int in 3:
		box(Vector3(0.05, 0.008, 0.004), Vector3(0.0 + i * 0.055, foot, 0.051), ["#d06a28 r0.3", "#c79a3a r0.4", "#2f6f73 r0.4"][i])
	cylinder(0.014, 0.02, Vector3(size.x / 2.0, foot, 0.055), "#a79f8d r0.4").rotation.x = PI / 2.0
	_lamp = ball(0.006, Vector3(size.x / 2.0 - 0.04, foot, 0.053), "#ff3a24 g3")
	handle("Switch the monitor", Vector3(size.x + 0.2, tall, 0.3), Vector3(0, high, -0.08), func(_player: Player) -> void:
		sound("click", Vector3(0, high, 0.1), -10.0)
		_switch(not _screen.on))
	if turns_map:
		rounded(Vector3(0.2, 0.09, 0.05), 0.012, Vector3(0, high - tall / 2.0 - 0.07, 0.04), "#5b5e63 r0.5")
		cylinder(0.024, 0.02, Vector3(0.045, high - tall / 2.0 - 0.07, 0.07), "#d06a28 r0.3").rotation.x = PI / 2.0
		words("MAP", 0.026, Vector3(-0.04, high - tall / 2.0 - 0.07, 0.0665), Color("#d9cfb8"), "bold")
		handle("Next map", Vector3(0.22, 0.1, 0.1), Vector3(0, high - tall / 2.0 - 0.07, 0.07), func(_player: Player) -> void:
			sound("click", Vector3(0, high - 0.4, 0.1), -10.0, 1.2)
			var map := _screen.net.art(&"weather") as WeatherMap
			if map != null:
				map.turn(1))
	if unseen:
		FloorManager.when_complete(StudioA.hide_from_news_cameras.bind(self))


func capture() -> Variant:
	return _screen.on


func restore(state: Variant) -> void:
	_switch(bool(state))


func _switch(now: bool) -> void:
	_screen.on = now
	_lamp.visible = now
