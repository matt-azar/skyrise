class_name RestBarDrink
## Small drinks over the bar: hands the player a filled glass to finish.


static func hand(player: Player, kind: String, title: String, line: String, color: Color, foam := 0.0) -> Held:
	var glass := HotelGlass.new(kind)
	glass.fill(0.9, color, foam)
	var held := Held.new(&"drink", title, Vector3(0.09, glass.height(), 0.09))
	held.add_child(glass)
	held.data = {"level": 0.9}
	held.pose = Transform3D(Basis.from_euler(Vector3(0.05, 0.4, 0)), Vector3(0.19, -0.27, -0.46))
	held.verb = "Drink"
	held.on_use = func(by: Player) -> void:
		if float(held.data.level) <= 0.0:
			return
		var first := float(held.data.level) > 0.89
		held.data["level"] = maxf(float(held.data.level) - 0.31, 0.0)
		if held.data.level < 0.02:
			held.data["level"] = 0.0
		glass.fill(held.data.level, color, foam * float(held.data.level))
		Sounds.play(by.camera, "slurp", Vector3(0, -0.1, -0.3), -16.0, 0.8)
		if first:
			Captions.say(by, line)
			RestBarTab.add(by, "1 " + title.to_lower())
		if held.data.level <= 0.0:
			held.id = &"empty_glass"
			held.title = "Empty glass"
			held.verb = ""
		Hands.of(by).describe()
	Hands.of(player).take(held)
	return held
