extends Prop
## The board beside the escape door that says what is outside. Pull the cord and
## the plates turn over.

const PLATES: Array[Array] = [["TIME", ["DAY", "NIGHT", "EVENING", "SUNDAY"]], ["AIR", ["GOOD", "GOOD", "GOOD", "GOOD"]], ["STREET", ["QUIET", "WET", "QUIET", "BUSY"]], ["AT THE DOOR", ["NOBODY", "NOBODY", "NOBODY", "SOMEBODY"]], ["SAFE", ["YES", "YES", "YES", "ASK"]]]

var pulls := 0

var _plates: Array[Label3D] = []
var _busy := false


func _ready() -> void:
	remember()
	rounded(Vector3(1.05, 0.95, 0.07), 0.012, Vector3(0, 0, 0.035), "#6d7a6c r0.45 m0.2")
	box(Vector3(0.95, 0.12, 0.004), Vector3(0, 0.37, 0.072), "#e2b834 r0.6")
	for i: int in 5:
		rounded(Vector3(0.44, 0.11, 0.02), 0.006, Vector3(0.24, 0.22 - i * 0.145, 0.075), "#16181a r0.35")
	BarMesh.merge(self)
	words("OUTSIDE", 0.09, Vector3(0, 0.37, 0.077), Color("1c1e1e"), "sign")
	for i: int in 5:
		words(PLATES[i][0], 0.05, Vector3(-0.24, 0.22 - i * 0.145, 0.073), Color("f0ead2"), "sign")
		_plates.append(words("", 0.07, Vector3(0.24, 0.22 - i * 0.145, 0.087), Color("f4dc8a"), "sign"))
	tube([Vector3(0.56, 0.3, 0.05), Vector3(0.56, -0.28, 0.05)], 0.004, "chrome")
	ball(0.022, Vector3(0.56, -0.3, 0.05), "#c23a2c r0.35")
	handle("Ask what is outside", Vector3(1.2, 0.95, 0.12), Vector3(0.05, 0, 0.06), func(_player: Player) -> void: ask())
	_show()


func capture() -> Variant:
	return pulls


func restore(state: Variant) -> void:
	pulls = int(state)
	_show()


func ask() -> void:
	if _busy:
		return
	_busy = true
	pulls += 1
	sound("vault_flap", Vector3.ZERO, -4.0)
	for i: int in 9:
		for plate: Label3D in _plates:
			plate.text = ["", "NIGHT", "GOOD", "WET", "HALF", "NO"][randi() % 6]
		await get_tree().create_timer(0.07, false).timeout
	_show()
	_busy = false
	if pulls % 4 == 3:
		await get_tree().create_timer(1.0, false).timeout
		sound("vault_knock", Vector3(0, 0.2, -0.6), -8.0)


func _show() -> void:
	for i: int in 5:
		_plates[i].text = String((PLATES[i][1] as Array)[pulls % 4])
