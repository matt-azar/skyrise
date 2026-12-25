extends Prop
## Cake stands on the dresser. What is eaten is there again once nobody is looking.

const FULL: Array[int] = [5, 5, 4]
const KINDS: Array[String] = ["carrot_cake", "chocolate_cake", "croissant"]
const MODELS: Array[String] = ["carrot_cake", "strawberry_chocolate_cake", ""]
const AT: Array[Vector3] = [Vector3(-0.78, 1.062, 0.02), Vector3(-0.33, 1.142, 0.02), Vector3(0.14, 1.062, 0.02)]
const WAIT := 20.0

var left: Array[int] = [5, 5, 4]

var _whole: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	remember()
	for i: int in 3:
		var spot := pivot(AT[i])
		if MODELS[i].is_empty():
			for k: int in FULL[i]:
				var bun := RestPastryTreats.draw(spot, "croissant")
				bun.position = Vector3(0, 0.044, 0) if k == 3 else Vector3(cos(k * TAU / 3.0) * 0.066, 0, sin(k * TAU / 3.0) * 0.066)
				bun.rotation.y = -k * TAU / 3.0 + PI / 2.0
		else:
			var cake := (load("res://art/models/%s/%s.gltf" % [MODELS[i], MODELS[i]]) as PackedScene).instantiate() as Node3D
			spot.add_child(cake)
		_whole.append(spot)
		_handles.append(handle("", Vector3(0.3, 0.2, 0.3), AT[i] + Vector3(0, 0.06, 0), _use.bind(i)))
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return left


func restore(state: Variant) -> void:
	var was := state as Array
	for i: int in 3:
		left[i] = clampi(int(was[i]), 0, FULL[i]) if i < was.size() else FULL[i]
	_show()


func _use(player: Player, i: int) -> void:
	if left[i] <= 0:
		Captions.say(self, "The cake stand is empty.")
		return
	left[i] -= 1
	sound("hotel_china", AT[i], -16.0)
	Hands.of(player).take(RestPastryTreats.held(KINDS[i]))
	_show()
	var restaurant := Personne.of(self)
	if left[i] > 0 or restaurant == null:
		return
	await get_tree().create_timer(WAIT, false).timeout
	restaurant.when_unseen(self, AT[i], func() -> void:
		left[i] = FULL[i]
		_show())


func _show() -> void:
	const PROMPTS: Array[String] = ["Take some carrot cake", "Take some strawberry cake", "Take a croissant"]
	for i: int in 3:
		_handles[i].prompt = PROMPTS[i] if left[i] > 0 else "Look at the cake stand"
		if MODELS[i].is_empty():
			for k: int in FULL[i]:
				(_whole[i].get_child(k) as Node3D).visible = k < left[i]
		else:
			_whole[i].visible = left[i] > 0
