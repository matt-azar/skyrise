class_name HauntedFrontGrave
extends HauntedProp
## A small stone in the pet cemetery. The words are in data/haunted_front.json.
## The tortoise's has a bell on a string, in case of a mistake.

@export var who := "biscuit"

var _bell: Node3D


func _ready() -> void:
	var carved: Array = HauntedFrontKit.data().graves[who]
	var small: Array[float] = [0.056, 0.032, 0.03]
	var y := 0.44
	for i: int in 3:
		var text := String(carved[i])
		if text.is_empty():
			continue
		var label := words(text, small[i], Vector3(0, y, 0.053), Color("1d1c19"), "serif_bold" if i == 0 else "serif")
		label.shaded = true
		if text.length() > 9 and i == 0:
			label.pixel_size *= 9.0 / text.length()
		y -= 0.075 if i == 0 else 0.05
	handle("Read the stone", Vector3(0.44, 0.6, 0.16), Vector3(0, 0.3, 0), func(_by: Player) -> void:
		var told := " ".join(PackedStringArray(carved.slice(0, 3))).replace("\n", " ").replace("  ", " ").strip_edges()
		Captions.say(self, "%s. %s" % [told, carved[3]]))
	if who == "gerald":
		_hang_bell()


## Rings the tortoise's bell from above ground. Something rings back.
func ring(_by: Player = null) -> void:
	_shake(0.0)
	Captions.say(self, "You ring the bell.")
	get_tree().create_timer(2.4).timeout.connect(func() -> void:
		_shake(-3.0)
		Captions.say(self, "It rings back. Twice."))


func _hang_bell() -> void:
	tube([Vector3(0.34, 0, 0.1), Vector3(0.34, 0.5, 0.1), Vector3(0.36, 0.56, 0.1), Vector3(0.42, 0.56, 0.1), Vector3(0.44, 0.52, 0.1)], 0.007, "haunted_iron")
	tube([Vector3(0.44, 0.47, 0.1), Vector3(0.45, 0.2, 0.12), Vector3(0.44, 0.0, 0.14)], 0.002, "#a89468 r1")
	_bell = pivot(Vector3(0.44, 0.52, 0.1))
	lathe([Vector2(0.034, -0.05), Vector2(0.03, -0.04), Vector2(0.022, -0.01), Vector2(0.01, 0.0), Vector2(0, 0.002)], Vector3.ZERO, "haunted_brass", _bell)
	handle("Ring the bell", Vector3(0.14, 0.2, 0.14), Vector3(0.44, 0.48, 0.1), ring)
	var timer := Timer.new()
	timer.wait_time = 41.0
	timer.autostart = true
	timer.timeout.connect(func() -> void:
		var house := HauntedHouse.of(self)
		if house != null and house.distance(global_position) < 16.0:
			_shake(-9.0))
	add_child(timer)


func _shake(volume: float) -> void:
	sound("haunted_front_little_bell", Vector3(0.44, 0.5, 0.1), volume)
	var tween := create_tween()
	for i: int in 9:
		tween.tween_property(_bell, ^"rotation:z", (0.5 if i % 2 == 0 else -0.5) * (1.0 - i / 9.0), 0.07)
