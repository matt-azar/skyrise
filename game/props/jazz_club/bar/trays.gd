extends Prop
## A stack of copper trays at the service end. Carry one, or put an empty one back.

var _handle: Interactable


func _ready() -> void:
	for i: int in 4:
		var one := LullBarTray.make_plate()
		one.position = Vector3(0.002 * sin(i * 2.0), i * 0.0105, 0.002 * cos(i * 3.0))
		add_child(one)
	_handle = handle("Take a tray", Vector3(0.32, 0.09, 0.32), Vector3(0, 0.035, 0), func(player: Player) -> void:
		sound("bowling_bar_tin", Vector3(0, 0.04, 0), -16.0, 1.2)
		var item := Hands.of(player).item
		if item is LullBarTray and (item as LullBarTray).drinks.is_empty():
			Hands.of(player).discard()
		else:
			Hands.of(player).take(LullBarTray.new()))
	var clock := Timer.new()
	clock.wait_time = 0.5
	clock.timeout.connect(func() -> void:
		var item := Hands.carried(self)
		_handle.prompt = "Put the tray back" if item is LullBarTray and (item as LullBarTray).drinks.is_empty() else "Take a tray")
	add_child(clock)
	clock.start()
