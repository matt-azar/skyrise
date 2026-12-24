extends Prop
## Something to take from the ration store and use up: crackers in a tin, candy, or
## a paper cup for the water drums.

@export_enum("crackers", "candy", "cup") var what := "crackers"
@export var size := Vector3(0.4, 0.4, 0.4)
@export var at := Vector3(0, 0.2, 0)


func _ready() -> void:
	handle({"crackers": "Open a tin of crackers", "candy": "Take the lemon drops", "cup": "Take a cup"}[what] as String, size, at, func(player: Player) -> void:
		Hands.of(player).take(make(what))
		sound("vault_tin" if what != "cup" else "paper_bin", at, -8.0)
		if what == "crackers":
			Captions.say(self, "They sigh when you open them. Packed in 1962."))


static func make(kind: String) -> Held:
	match kind:
		"crackers":
			var tin := VaultKit.snack(&"vault_crackers", "Tin of crackers", "Eat one", Vector3(0.16, 0.2, 0.16), 6, "crunch", [
				"One. It tastes of tin.", "Two. It tastes of the same tin.", "Three. You begin to see what they meant.", "Four. Not bad, really.", "Five. Somebody has written on this one: SAVE ME ONE.", "Six. That is today's."])
			tin.pose = Transform3D(Basis(Vector3.UP, 0.4), Vector3(0.22, -0.34, -0.5))
			_add(tin, Blocks.rounded_mesh(Vector3(0.14, 0.18, 0.14), 0.008, "#8d9270 r0.45 m0.4"), Vector3(0, 0.09, 0))
			_add(tin, Blocks.box_mesh(Vector3(0.12, 0.004, 0.12), "#0f0f0e r0.9"), Vector3(0, 0.1795, 0))
			for i: int in 5:
				_add(tin, Blocks.box_mesh(Vector3(0.09, 0.05, 0.008), "#d9ab66 r0.85"), Vector3(0, 0.168, -0.034 + i * 0.016))
			_word(tin, "SURVIVAL\nCRACKER", 0.022, Vector3(0, 0.09, 0.0712))
			return tin
		"candy":
			var bag := VaultKit.snack(&"vault_candy", "Lemon drops", "Have one", Vector3(0.12, 0.06, 0.12), 4, "bite", [
				"Sour, then sweet, then 1962.", "It says two a day. Nobody is counting. Somebody is counting.", "Still lemon, just about.", "The last one always has lint on it."])
			_add(bag, Blocks.cylinder_mesh(Vector3(0.11, 0.05, 0.11), "#e2b834 r0.4 m0.3"), Vector3(0, 0.025, 0))
			for i: int in 6:
				_add(bag, Shapes.sphere(Vector3.ONE * 0.022, Blocks.material("#f4dc50 r0.3"), 8), Vector3(sin(i * 1.05) * 0.03, 0.052, cos(i * 1.05) * 0.03))
			return bag
	var cup := Held.new(&"vault_cup", "Paper cup", Vector3(0.08, 0.1, 0.08))
	cup.verb = "Drink"
	cup.data["water"] = 0.0
	_add(cup, Shapes.lathe(PackedVector2Array([Vector2(0, 0.003), Vector2(0.026, 0.0), Vector2(0.036, 0.09), Vector2(0.034, 0.09), Vector2(0.025, 0.005)]), Blocks.material("#ece6d2 r0.7")), Vector3.ZERO)
	var water := _add(cup, Blocks.cylinder_mesh(Vector3(0.062, 0.002, 0.062), "#bcdce6 r0.03"), Vector3(0, 0.074, 0))
	water.hide()
	cup.on_use = func(player: Player) -> void:
		if float(cup.data["water"]) <= 0.0:
			Captions.say(player, "Empty. The drums are in the water store.")
			return
		cup.data["water"] = 0.0
		water.hide()
		Sounds.play(player, "glug", Vector3.UP * 1.5, -10.0)
		Captions.say(player, "It tastes of the drum. That is the drum.")
	cup.set_meta(&"water", water)
	return cup


static func _add(parent: Node3D, mesh: Mesh, at_place: Vector3) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at_place
	parent.add_child(node)
	return node


static func _word(parent: Node3D, text: String, height: float, at_place: Vector3) -> void:
	var label := Label3D.new()
	label.text = text
	label.font = Lettering.font("bold")
	label.font_size = 48
	label.pixel_size = height / 48.0
	label.outline_size = 0
	label.modulate = Color("1f2a1c")
	label.position = at_place
	parent.add_child(label)
