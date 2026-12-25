extends Prop
## Pip's tambourine, on its nail at the windlass-bitts. Take it and play it.

var there := true

var _look: Node3D
var _handle: Interactable


func _ready() -> void:
	_look = pivot(Vector3.ZERO)
	_look.rotation = Vector3(PI / 2.0, 0, 0)
	part(MobyWorksTambourine.mesh(), Vector3.ZERO, _look)
	_handle = handle("", Vector3(0.32, 0.34, 0.12), Vector3.ZERO, _on_used)
	_show()


func _on_used(player: Player) -> void:
	var hands := Hands.of(player)
	if there:
		there = false
		hands.take(MobyWorksTambourine.make())
		sound("moby_works_tambourine_shake")
		Captions.say(self, "Pip's tambourine. “...it makes me jingle all over like my tambourine...”")
	elif Hands.has(self, "tambourine"):
		there = true
		hands.discard()
		sound("moby_works_tambourine_shake", Vector3.ZERO, -4.0, 0.9)
	_show()


func _show() -> void:
	_look.visible = there
	_handle.prompt = "Take down the tambourine" if there else "Hang up the tambourine"
