class_name PlantPunchClock
extends Prop
## The time clock and its rack of cards. Take the blank one and punch it. Every
## card but one has an OUT for each IN.

const NAMES: Array[String] = ["ABEL", "BRANNIGAN", "CZERNY", "DUFFY", "ELIAS", "FAUST", "GRUBER", "HALLORAN", "IVY", "JUDGE"]

var punches: Array[String] = []

var _blank: Node3D
var _take: Interactable
var _hour: Node3D
var _minute: Node3D


func _ready() -> void:
	remember()
	var made := BowlingAssembly.new()
	made.box(Vector3(0.1, 1.0, 0.06), Vector3(-0.45, 0.5, 0.08), PlantKit.BLACK)
	made.rounded(Vector3(0.46, 0.62, 0.3), 0.02, Vector3(-0.45, 1.3, 0.17), "#4a2e1a r0.35")
	made.box(Vector3(0.5, 0.05, 0.34), Vector3(-0.45, 1.0, 0.17), PlantKit.BRASS)
	made.cylinder(0.17, 0.02, Vector3(-0.45, 1.42, 0.325), PlantKit.BRASS, Vector3(90, 0, 0), 28)
	made.cylinder(0.155, 0.024, Vector3(-0.45, 1.42, 0.325), PlantKit.FACE, Vector3(90, 0, 0), 28)
	for i: int in 12:
		made.box(Vector3(0.008, 0.024, 0.002), Vector3(-0.45, 1.42, 0.338) + Vector3(sin(TAU * i / 12.0), cos(TAU * i / 12.0), 0) * 0.135, "#1a1814 r0.6", Vector3(0, 0, -30 * i))
	made.box(Vector3(0.14, 0.02, 0.02), Vector3(-0.45, 1.13, 0.325), "#0b0a09 r0.9")
	made.text("IN      OUT", 0.032, Vector3(-0.45, 1.18, 0.322), "#d9b566 r0.4 m0.6", "deco")
	made.box(Vector3(0.94, 0.9, 0.03), Vector3(0.42, 1.45, 0.015), PlantKit.GREEN)
	made.text("TIME CARDS", 0.055, Vector3(0.42, 1.84, 0.032), "#e8dcb4 r0.5", "deco")
	for i: int in 12:
		var at := Vector3(0.12 + (i % 4) * 0.2, 1.68 - i / 4 * 0.26, 0.04)
		made.box(Vector3(0.12, 0.05, 0.03), at + Vector3(0, -0.09, 0.0), PlantKit.BLACK)
		if i < NAMES.size():
			made.box(Vector3(0.095, 0.19, 0.003), at, "#d9c89a r0.85")
			made.text(NAMES[i], 0.018, at + Vector3(0, 0.075, 0.003), "#25356b r0.8", "typed")
			for line: int in 3:
				made.box(Vector3(0.07, 0.003, 0.001), at + Vector3(0, 0.045 - line * 0.02, 0.002), "#6a5a48 r0.9")
			await FloorManager.breathe(self) # Letters take a while.
	part(made.build(), Vector3.ZERO)
	_hour = _hand(0.08, 0.012)
	_minute = _hand(0.125, 0.008)
	_blank = pivot(Vector3(0.52, 1.16, 0.045))
	_card(_blank)
	handle("Ivy's card", Vector3(0.14, 0.22, 0.05), Vector3(0.12, 1.16, 0.06), func(_player: Player) -> void:
		sound("page", Vector3(0.1, 1.2, 0), -10.0)
		Captions.say(self, "IVY, temporary. IN 7:58. IN 7:58. IN 7:58. Not one OUT.", 4.0))
	_take = handle("Take the blank card", Vector3(0.14, 0.22, 0.06), _blank.position + Vector3(0, 0, 0.02), _on_card)
	handle("Punch the clock", Vector3(0.44, 0.5, 0.3), Vector3(-0.45, 1.25, 0.24), _on_punch)
	var timer := Timer.new()
	timer.wait_time = 2.0
	timer.autostart = true
	timer.timeout.connect(_show_time)
	add_child(timer)
	_show_time()


func capture() -> Variant:
	return punches.duplicate()


func restore(state: Variant) -> void:
	punches.assign(state)


func _hand(long: float, wide: float) -> Node3D:
	var hand := pivot(Vector3(-0.45, 1.42, 0.342))
	box(Vector3(wide, long, 0.002), Vector3(0, long / 2.0 - 0.015, 0), "#141614 r0.5", hand)
	return hand


func _show_time() -> void:
	var now := Time.get_time_dict_from_system()
	_minute.rotation.z = -TAU * now.minute / 60.0
	_hour.rotation.z = -TAU * (now.hour % 12 + now.minute / 60.0) / 12.0


static func _card(parent: Node3D) -> void:
	var made := BowlingAssembly.new()
	made.box(Vector3(0.095, 0.19, 0.003), Vector3.ZERO, "#e2d3a8 r0.85")
	made.box(Vector3(0.095, 0.02, 0.004), Vector3(0, 0.08, 0), "#8a2015 r0.8")
	var node := MeshInstance3D.new()
	node.mesh = made.build()
	parent.add_child(node)


func _on_card(player: Player) -> void:
	var hands := Hands.of(player)
	if Hands.has(self, "plant_card"):
		hands.discard()
		_blank.show()
		_take.prompt = "Take your card"
	else:
		var item := Held.new(&"plant_card", "Time card", Vector3(0.1, 0.01, 0.19))
		var holder := Node3D.new()
		holder.rotation.x = -0.3
		holder.position.y = 0.1
		item.add_child(holder)
		_card(holder)
		item.verb = "Read"
		item.on_use = func(by: Player) -> void:
			Captions.say(by, "Nothing on it yet." if punches.is_empty() else ".  ".join(punches.slice(-4)) + ".", 4.0)
		hands.take(item)
		_blank.hide()
		_take.prompt = "Put your card back"
	sound("page", _blank.position, -10.0, 1.2)


func _on_punch(_player: Player) -> void:
	if not Hands.has(self, "plant_card"):
		sound("plant_detent", Vector3(-0.45, 1.1, 0.3), -8.0)
		Captions.say(self, "It wants a card. There is a blank one in the rack.")
		return
	var now := Time.get_datetime_dict_from_system()
	var day: String = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"][now.weekday]
	var hour := int(now.hour) % 12
	var line := "%s %s %d:%02d %s" % ["IN" if punches.size() % 2 == 0 else "OUT", day, 12 if hour == 0 else hour, now.minute, "PM" if now.hour >= 12 else "AM"]
	punches.append(line)
	sound("plant_punch", Vector3(-0.45, 1.1, 0.3), -2.0)
	fact("plant_punch_clock")
	Captions.say(self, line + (". You are on the payroll." if punches.size() == 1 else ""))


func _physics_process(_delta: float) -> void:
	if not _blank.visible and Engine.get_physics_frames() % 60 == 0 and not Hands.has(self, "plant_card"):
		_blank.show()
		_take.prompt = "Take your card"
