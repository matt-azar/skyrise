extends Prop
## Letters from listeners, in their pigeonholes.

const LETTERS := 8


func _ready() -> void:
	words("LISTENER  MAIL", 0.1, Vector3(0, 2.0, 0.012), Color("e8dcc0"), "round")
	for i: int in LETTERS:
		var holder := pivot(Vector3(-0.525 + (i % 4) * 0.35, 1.475 - floorf(i / 4.0) * 0.4, 0.085))
		holder.rotation = Vector3(-0.2, 0, [0.03, -0.05, 0.02, 0.06, -0.03, 0.04, -0.02, 0.05][i])
		var letter := Document.new()
		letter.name = "Letter"
		letter.text = "radio_lobby/mail_%d" % (i + 1)
		letter.lying = false
		holder.add_child(letter)
