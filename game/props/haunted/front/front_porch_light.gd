class_name HauntedFrontPorchLight
extends Prop
## The lantern over the front door. It burns without oil, and dips for a knock.


func _ready() -> void:
	var flame := HauntedFlame.add_to(self, Vector3(0, 0.03, 0), 2.6)
	var house := HauntedHouse.of(self)
	if house != null:
		house.news.connect(func(what: StringName, _about: Dictionary) -> void:
			if what == &"knock":
				flame.gutter(2.0))
