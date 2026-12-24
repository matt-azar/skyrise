extends LabFilesInside
## A light bulb that is lit, and is not connected to anything.

var is_lit := true
var is_here := true
var _bulb: Node3D
var _take: Interactable


func fill() -> void:
	straw(70, 0.12)
	_bulb = _made(is_lit)
	_bulb.position = Vector3(-0.08, 0.14, 0.1)
	_bulb.rotation = Vector3(0, 0.5, 1.25)
	add_child(_bulb)
	paper("bulb_tag", Vector3(0.2, 0.125, 0.12), 0.15)
	_take = use("", Vector3(0.2, 0.16, 0.18), Vector3(-0.06, 0.16, 0.1), func(player: Player) -> void:
		if Hands.has(self, "lab_files_bulb"):
			var held := Hands.of(player).give()
			is_lit = bool(held.data.lit)
			held.queue_free()
			is_here = true
		elif is_here:
			is_here = false
			_give(player)
		else:
			tell("A warm place in the straw.")
			is_here = true # It is back, the next time you look.
			is_lit = true
		_show())
	_show()


func _give(player: Player) -> void:
	var held := Held.new(&"lab_files_bulb", "Light bulb, lit" if is_lit else "Light bulb, resting", Vector3(0.07, 0.11, 0.07))
	held.add_child(_made(is_lit))
	held.data = {"lit": is_lit}
	held.verb = "Say thank you"
	held.pose = Transform3D(Basis.IDENTITY, Vector3(0.16, -0.18, -0.38))
	held.on_use = func(by: Player) -> void:
		var on := not bool(held.data.lit)
		held.data.lit = on
		held.title = "Light bulb, lit" if on else "Light bulb, resting"
		held.get_child(0).queue_free()
		held.add_child(_made(on))
		Sounds.play(by, "lab_files_lamp", Vector3.ZERO, -14.0, 1.6)
		Captions.say(by, "It comes back on. You're welcome." if on else "It goes out, pleased.")
		Hands.of(by).describe()
	Hands.of(player).take(held)


static func _made(lit: bool) -> Node3D:
	var node := MeshInstance3D.new()
	var art := BowlingAssembly.new()
	art.lathe([Vector2(0.0, 0.0), Vector2(0.008, 0.0), Vector2(0.013, 0.006), Vector2(0.0135, 0.01), Vector2(0.0125, 0.012), Vector2(0.0135, 0.015), Vector2(0.0125, 0.018), Vector2(0.0135, 0.021), Vector2(0.0125, 0.026)], Vector3.ZERO, "#b08d4a r0.35 m0.85", Vector3.ZERO, 16)
	art.lathe([Vector2(0.0125, 0.026), Vector2(0.018, 0.045), Vector2(0.029, 0.065), Vector2(0.031, 0.08), Vector2(0.024, 0.098), Vector2(0.0, 0.108)], Vector3.ZERO, "#fff0cc g4" if lit else "#d9d6ca r0.2", Vector3.ZERO, 20)
	node.mesh = art.build()
	return node


func _show() -> void:
	_bulb.visible = is_here
	_take.prompt = "Take the bulb" if is_here else "Put it back" if Hands.has(self, "lab_files_bulb") else "Feel the straw"


func capture() -> Variant:
	return {"lit": is_lit}


func restore(state: Variant) -> void:
	is_lit = bool(state.lit)
	is_here = true
	_show()
