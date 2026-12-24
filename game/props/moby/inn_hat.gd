extends Prop
## Queequeg's beaver hat, "a very tall one, by the by", on its peg. Some nights it goes out.

var is_out := false

var _hat: MeshInstance3D
var _handle: Interactable


func _ready() -> void:
	remember()
	add_to_group(MobyInnParts.NIGHT)
	var peg := cylinder(0.012, 0.13, Vector3(0, 1.72, 0.05), "#4a3524 r0.75")
	peg.rotation.x = PI / 2.0 - 0.25
	box(Vector3(0.16, 0.09, 0.02), Vector3(0, 1.70, 0.01), "moby_beam_loose")
	_hat = MobyInnParts.add(self, "hat", Vector3(0, 1.62, 0.17))
	_hat.rotation = Vector3(0.12, 0, 0)
	_handle = handle("", Vector3(0.34, 0.4, 0.34), Vector3(0, 1.72, 0.17), func(_player: Player) -> void:
		if is_out:
			Captions.say(self, "Only the peg. “He commenced dressing at top by donning his beaver hat.” He has got that far.")
			return
		sound("hotel_sheets", Vector3(0, 1.7, 0.2), -16.0, 1.3)
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(_hat, "position", Vector3(0, 1.80, 0.32), 0.5)
		tween.tween_interval(1.2)
		tween.tween_property(_hat, "position", Vector3(0, 1.62, 0.17), 0.5)
		Captions.say(self, "A new beaver hat, and very tall. In the crown, a card: Q. HIS HAT. NOT FOR SALE EITHER."))
	_show()


func in_the_night() -> void:
	is_out = not is_out
	_show()


func capture() -> Variant:
	return is_out


func restore(state: Variant) -> void:
	is_out = bool(state)
	_show()


func _show() -> void:
	_hat.visible = not is_out
	_handle.prompt = "Look at the empty peg" if is_out else "Look at the hat"
