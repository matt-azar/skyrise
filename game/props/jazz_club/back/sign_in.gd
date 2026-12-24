class_name LullBackSignIn
extends LullBackProp
## The sign-in sheet by the stage door. Everybody is in. Nobody has signed out.

const IN: Array[Array] = [["G. Lull", "4:00", "typed"], ["Mrs. Tibbs", "4:30", "serif_italic"], ["C. Vane", "7:15", "script"], ["Pearl O.", "7:30", "hand"], ["Dolly", "7:45", "hand"], ["S. Ellery", "8:20", "script"], ["hatch", "8:59", "hand"], ["Birdie K.", "9:00", "hand"], ["Ivy", "Tues.", "serif_italic"], ["T. Marsh", "", "hand"]]

var signed := false

var _yours: Label3D
var _pencil: Node3D


func _ready() -> void:
	remember()
	var ink := Color("2a2f4a")
	words("PERFORMERS & STAFF", 0.016, Vector3(0, 0.19, 0.004), Color("2a2620"), "typed")
	for at: Array in [["NAME", -0.07], ["IN", 0.045], ["OUT", 0.1]]:
		words(String(at[0]), 0.011, Vector3(float(at[1]), 0.165, 0.004), Color("8a3a2c"), "typed")
	for i: int in IN.size():
		var y := 0.143 - i * 0.0272
		var name_ := words(String(IN[i][0]), 0.019, Vector3(-0.115, y, 0.004), ink, String(IN[i][2]))
		name_.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		words(String(IN[i][1]), 0.016, Vector3(0.045, y, 0.004), ink, String(IN[i][2]))
	_yours = words("You      1:47", 0.021, Vector3(-0.115, 0.143 - IN.size() * 0.0272, 0.004), Color("3c3c40"), "hand")
	_yours.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_pencil = pivot(Vector3(0.16, 0.05, 0.02))
	var stub := BowlingAssembly.new()
	stub.tube([Vector3(0, 0.055, 0), Vector3(0, -0.05, 0)], 0.0035, "#c9a24a r0.5", 6)
	stub.lathe([Vector2(0, 0), Vector2(0.0035, 0.012)], Vector3(0, -0.062, 0), "#d8b98a r0.7", Vector3.ZERO, 6)
	stub.tube([Vector3(0, 0.055, 0), Vector3(0.01, 0.12, -0.012), Vector3(-0.02, 0.19, -0.016)], 0.0012, "#d9cfb4 r1", 4)
	put(stub, _pencil)
	handle("Sign in", Vector3(0.38, 0.46, 0.08), Vector3(0, 0, 0.03), func(_player: Player) -> void:
		if signed:
			say("You’re in. The OUT column is empty, all the way back to 1928.")
			return
		signed = true
		sound("penthouse_chalk", Vector3.ZERO, -22.0, 1.6)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_pencil, "position", Vector3(-0.1, -0.08, 0.03), 0.3)
		tween.tween_property(_pencil, "position", Vector3(0.05, -0.08, 0.03), 0.6)
		tween.tween_callback(_show)
		tween.tween_property(_pencil, "position", Vector3(0.16, 0.05, 0.02), 0.4)
		say("You sign in. Under IN, you put what every clock says."))
	_show()


func _show() -> void:
	_yours.visible = signed


func capture() -> Variant:
	return signed


func restore(state: Variant) -> void:
	signed = bool(state)
	_show()
