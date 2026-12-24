extends LabFilesInside
## Sounds, canned. Take one and open it. The last sort is silence.

const KINDS: Array[Dictionary] = [
	{"name": "Applause", "color": "#8a2f26 r0.35 m0.3", "sound": "radio_applause", "says": "Applause. For you, you think."},
	{"name": "Laughter", "color": "#c98f2a r0.35 m0.3", "sound": "radio_cart_laughter", "says": "Laughter. It has gone off a little."},
	{"name": "Silence", "color": "#6d7a74 r0.35 m0.3", "sound": "lab_files_hush", "says": ""},
]

var left: Array = [6, 6, 6]
var _cans: Array = [[], [], []]
var _takes: Array[Interactable] = []


func fill() -> void:
	straw(20, 0.02)
	for k: int in 3:
		for i: int in 6:
			var at := Vector3((k - 1) * 0.25 + (i % 2 - 0.5) * 0.1, 0.025 + (0.112 if i >= 4 else 0.0), 0.12 - (i / 2 % 2) * 0.12)
			var art := BowlingAssembly.new()
			_can(art, KINDS[k])
			_cans[k].append(crate.part(art.build(), at, self))
		var take := use("Take a can of %s" % String(KINDS[k].name).to_lower(), Vector3(0.22, 0.24, 0.28), Vector3((k - 1) * 0.25, 0.14, 0.09), _take.bind(k))
		take.name = String(KINDS[k].name)
		_takes.append(take)
	_show()


func _can(art: BowlingAssembly, kind: Dictionary) -> void:
	art.lathe([Vector2(0.0, 0.0), Vector2(0.043, 0.0), Vector2(0.044, 0.006), Vector2(0.041, 0.01), Vector2(0.041, 0.1), Vector2(0.044, 0.104), Vector2(0.044, 0.11), Vector2(0.04, 0.11), Vector2(0.039, 0.106), Vector2(0.0, 0.106)], Vector3.ZERO, "#b4b8b9 r0.3 m0.85", Vector3.ZERO, 20)
	art.lathe([Vector2(0.0415, 0.012), Vector2(0.0415, 0.098)], Vector3.ZERO, kind.color, Vector3.ZERO, 20)
	art.box(Vector3(0.06, 0.034, 0.002), Vector3(0, 0.057, 0.0405), "#ece6d4 r0.8")
	art.text(String(kind.name).to_upper(), 0.0125, Vector3(0, 0.061, 0.0418), "#26241f r0.8", "sign")
	art.text("1 PORTION", 0.008, Vector3(0, 0.048, 0.0418), "#26241f r0.8", "typed")


func _take(player: Player, k: int) -> void:
	if int(left[k]) <= 0:
		tell("None left. Listen to the quiet for a while, and there may be more." if k == 2 else "None left.")
		return
	left[k] = int(left[k]) - 1
	var art := BowlingAssembly.new()
	_can(art, KINDS[k])
	var held := LabFilesKit.held(&"lab_files_can", "Can of " + String(KINDS[k].name).to_lower(), art, Vector3(0.09, 0.11, 0.09), "Open it")
	held.on_use = func(by: Player) -> void:
		held.on_use = Callable()
		held.verb = ""
		held.title = "Empty can"
		Hands.of(by).describe()
		_let_out(by, k)
	Hands.of(player).take(held)
	hear("lab_files_tin", -14.0, 1.3)
	_show()


static func _let_out(by: Player, k: int) -> void:
	Sounds.play(by, "lab_files_tin", Vector3.ZERO, -8.0, 1.5)
	if k < 2:
		Sounds.play(by, KINDS[k].sound, Vector3(0, 1.5, 0), -6.0)
		Captions.say(by, KINDS[k].says)
		return
	Sounds.play(by, KINDS[k].sound, Vector3.ZERO, -4.0)
	Captions.say(by, "                ", 5.0)
	await by.get_tree().create_timer(1.0).timeout
	var room := AudioServer.get_bus_index(Sounds.ROOM_BUS)
	AudioServer.set_bus_mute(room, true)
	await by.get_tree().create_timer(5.0).timeout
	AudioServer.set_bus_mute(room, false)


func _show() -> void:
	for k: int in 3:
		for i: int in 6:
			(_cans[k][i] as Node3D).visible = i < int(left[k])


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	left = (state as Array).map(func(count: float) -> int: return int(count))
	_show()
