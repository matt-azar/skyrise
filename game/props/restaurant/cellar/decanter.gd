class_name RestCellarDecanter
## The decanter to carry through the house. Its id is "decanter:" and the wine's.


static func held(facts: Dictionary, level: float, silt: float) -> Held:
	var made := Held.new("decanter:" + String(facts.id), String(facts.name), Vector3(0.18, 0.24, 0.18))
	var glass := RestCellarGlass.new("decanter")
	glass.name = "Glass"
	made.add_child(glass)
	made.data = {"id": facts.id, "name": facts.name, "color": facts.color, "level": level, "silt": silt}
	made.pose = Transform3D(Basis(Vector3.BACK, -0.08), Vector3(0.2, -0.36, -0.55))
	made.verb = "Taste"
	made.on_use = func(by: Player) -> void:
		if pour(made, 0.06):
			Sounds.play(made, "penthouse_sip", Vector3.ZERO, -8.0)
			Captions.say(made, "Straight from the decanter. Nobody saw." if silt < 0.05 else "Straight from the decanter. A little gritty. Nobody saw.")
			Hands.of(by).describe()
	show(made)
	return made


static func color(made: Held) -> Color:
	return Color(String(made.data.color)).lerp(Color("4a3426"), clampf(float(made.data.silt) * 4.0, 0.0, 0.6))


static func show(made: Held) -> void:
	(made.get_node(^"Glass") as RestCellarGlass).fill(float(made.data.level), color(made))


## Takes some out. False if there is nothing left.
static func pour(made: Held, amount := 0.13) -> bool:
	if float(made.data.level) <= 0.02:
		return false
	made.data["level"] = maxf(float(made.data.level) - amount, 0.0)
	show(made)
	if float(made.data.level) <= 0.02:
		made.verb = ""
		made.title = "Empty decanter"
	return true
