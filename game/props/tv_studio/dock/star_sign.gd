extends Prop
## The station's old star sign, with bulbs that chase each other round it.

var on := true

var _bulbs: Array[MeshInstance3D] = []
var _light: OmniLight3D
var _handle: Interactable
var _time := 0.0
var _phase := -1


func _ready() -> void:
	remember()
	var outline := AtticKit.star(0.62)
	for set_number: int in 3:
		var group := pivot(Vector3.ZERO)
		for i: int in 30:
			if i % 3 != set_number:
				continue
			var edge := i / 3
			var at := outline[edge].lerp(outline[(edge + 1) % 10], (i % 3) / 3.0) * 0.86
			AtticKit.ball(group, Vector3.ONE * 0.045, Vector3(at.x, at.y + 0.6, 0.075), "#ffd9a0 g3", Vector3.ZERO, 8)
		AtticKit.fuse(group)
		_bulbs.append(group.get_child(group.get_child_count() - 1) as MeshInstance3D)
	_light = lamp(Vector3(0, 0.6, 0.6), Color("ffc07a"), 0.7, 3.0)
	_handle = handle("", Vector3(1.0, 1.0, 0.2), Vector3(0, 0.6, 0.05), func(_by: Player) -> void:
		on = not on
		sound("switch", Vector3(0, 0.6, 0), -6.0, 0.8)
		_show())
	_show()


func capture() -> Variant:
	return on


func restore(state: Variant) -> void:
	on = bool(state)
	_show()


func _show() -> void:
	_handle.prompt = "Turn off the star" if on else "Turn on the star"
	_light.visible = on
	for i: int in 3:
		_bulbs[i].material_override = Blocks.material("#ffd9a0 g3" if on and i != _phase else "#6a5a44 r0.3")


func _process(delta: float) -> void:
	if not on:
		return
	_time += delta
	if int(_time * 2.5) % 3 != _phase:
		_phase = int(_time * 2.5) % 3
		_show()
