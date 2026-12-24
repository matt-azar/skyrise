class_name RomeCaesarSeal
extends Prop
## Letters, wax and Caesar's ring. The sealed ones pile up.

const TO: Array[String] = ["the Senate", "Cleopatra, care of the Nile", "the Tenth Legion", "Cassius", "the man about the roof"]
const NOTES: Array[String] = ["“Shall Caesar send a lie?” It is short.", "Affectionate, with three corrections.", "They are to keep their boots dry.", "He asks if Cassius is eating.", "It still rains in. He knows it is supposed to."]

var sealed := 0

var _letters: Array[Node3D] = []
var _handle: Interactable
var _busy := false


func _ready() -> void:
	for i: int in 5:
		var letter := pivot(Vector3(0.17, 0.004 + i * 0.009, 0))
		letter.rotation.y = [0.1, -0.14, 0.22, -0.05, 0.16][i]
		box(Vector3(0.17, 0.007, 0.11), Vector3.ZERO, "#e2d3ab r0.9", letter)
		box(Vector3(0.171, 0.0075, 0.004), Vector3.ZERO, "#a8925f r0.9", letter)
		cylinder(0.017, 0.005, Vector3(0, 0.005, 0), "#8a1a16 r0.35", letter)
		words("C", 0.02, Vector3(0, 0.0082, 0), Color("4a0c0a"), "serif_bold", letter).rotation.x = -PI / 2.0
		_letters.append(letter)
	_handle = handle("Seal a letter", Vector3(0.52, 0.16, 0.24), Vector3(0.04, 0.07, 0), func(_player: Player) -> void: seal())
	remember()
	_show()


func seal() -> void:
	if _busy:
		return
	if sealed >= 5:
		sealed = 0
		sound("page", Vector3.ZERO, -8.0)
		Captions.say(self, "The messenger takes them. Nobody saw the messenger.", 3.4)
		_show()
		return
	_busy = true
	sound("rome_caesar_hiss", Vector3(0, 0.1, 0), -18.0, 1.6)
	await get_tree().create_timer(0.7, false).timeout
	sound("rome_caesar_stamp", Vector3(0, 0.1, 0), -6.0)
	Captions.say(self, "To %s. %s" % [TO[sealed], NOTES[sealed]], 3.8)
	sealed += 1
	_show()
	_busy = false


func _show() -> void:
	for i: int in 5:
		_letters[i].visible = i < sealed
	_handle.prompt = "Send the letters" if sealed >= 5 else "Seal a letter"


func capture() -> Dictionary:
	return {"sealed": sealed}


func restore(state: Dictionary) -> void:
	sealed = clampi(int(state.get("sealed", 0)), 0, 5)
	_show()
