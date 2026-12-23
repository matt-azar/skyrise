class_name PoolCueRack
extends Prop
## Eight places for cues, and seven cues. The one marked IVY is always empty.

const NAMES: Array[String] = ["WALT", "DOT", "SAL", "MR. PELL", "IVY", "HOUSE", "HOUSE", "HOUSE"]
const IVY := 4
const APART := 0.135
const FOOT := Vector3(-0.8, 0.372, 0.085)

var _cues: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	for i: int in NAMES.size():
		var at := _place(i)
		words(NAMES[i], 0.017, Vector3(at.x, 0.327, 0.146), Color("2a1a08"), "bold")
		var cue: MeshInstance3D = null
		if i != IVY:
			cue = PoolKit.cue()
			add_child(cue)
			cue.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0 - 0.012), at + Vector3(0, PoolKit.CUE_LENGTH, -0.012))
		_cues.append(cue)
		_handles.append(handle("", Vector3(APART * 0.96, 1.5, 0.1), at + Vector3(0, 0.72, 0.01), _use.bind(i)))
	PoolKit.chalk(self, Vector3(0.59, 1.049, 0.1)).rotation.y = 0.5
	PoolKit.chalk(self, Vector3(0.66, 1.049, 0.09)).rotation.y = 0.1
	PoolKit.chalk(self, Vector3(0.555, 1.049, 0.075)).rotation.y = 0.9
	var rack := PoolKit.triangle()
	add_child(rack)
	rack.transform = Transform3D(Basis(Vector3.BACK, PI / 6.0) * Basis(Vector3.RIGHT, PI / 2.0), Vector3(0.62, 1.36, 0.045))
	handle("Take some chalk", Vector3(0.3, 0.2, 0.14), Vector3(0.62, 1.08, 0.1), _take_chalk)
	Blocks.light_from_probes(self)
	_describe()


func _place(i: int) -> Vector3:
	return FOOT + Vector3(i * APART, 0, 0)


func _describe() -> void:
	for i: int in NAMES.size():
		if i == IVY:
			_handles[i].prompt = "Look at the empty place"
		elif not _cues[i].visible:
			_handles[i].prompt = "Put the cue back"
		elif NAMES[i] == "HOUSE":
			_handles[i].prompt = "Take a house cue"
		else:
			_handles[i].prompt = "Take %s's cue" % NAMES[i].capitalize()


func _use(player: Player, i: int) -> void:
	if i == IVY:
		sound("bowling_cue_wood", _place(i), -14.0, 0.8)
		Captions.say(self, "It slides out again. It won't stay in this one." if Hands.has(self, "cue") \
				else "The felt is worn right through. Every Tuesday would do that.", 4.0)
	elif _cues[i].visible:
		_cues[i].hide()
		sound("bowling_cue_wood", _place(i), -4.0)
		var held := Held.new(StringName("cue:%d" % i), "House cue" if NAMES[i] == "HOUSE" else NAMES[i].capitalize() + "'s cue", Vector3(0.05, 1.47, 0.05))
		var cue := PoolKit.cue()
		cue.transform = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, PoolKit.CUE_LENGTH, 0))
		held.add_child(cue)
		held.pose = Transform3D(Basis.from_euler(Vector3(-0.32, 0.0, -0.1)), Vector3(0.27, -1.12, -0.42))
		held.verb = "Chalk the tip"
		held.on_use = func(by: Player) -> void:
			Sounds.play(by, "bowling_chalk", Vector3(0.2, 1.7, -0.4), -4.0)
			held.data["chalked"] = int(held.data.get("chalked", 0)) + 1
			if held.data.chalked == 5:
				Captions.say(by, "That is plenty of chalk.")
		Hands.of(player).take(held)
	elif Hands.has(self, "cue"):
		Hands.of(player).discard()
		_cues[i].show()
		sound("bowling_cue_wood", _place(i), -4.0, 0.9)
	else:
		Captions.say(self, "It is around here somewhere.")
	_describe()


func _take_chalk(player: Player) -> void:
	if Hands.has(self, "cue"):
		var held := Hands.carried(self)
		held.on_use.call(player)
		return
	var chalk := Held.new(&"chalk", "Chalk", Vector3(0.022, 0.02, 0.022))
	PoolKit.chalk(chalk, Vector3(0, 0.009, 0))
	chalk.pose = Transform3D(Basis.from_euler(Vector3(0.3, 0.5, 0)), Vector3(0.12, -0.12, -0.28))
	chalk.verb = "Blow off the dust"
	chalk.on_use = func(by: Player) -> void:
		Captions.say(by, "Blue on your fingers. It was used today.")
	Hands.of(player).take(chalk)
