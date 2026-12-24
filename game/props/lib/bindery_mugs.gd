extends Prop
## Two white mugs. One is paste and one is tea. They never agree on which.

var tea := 0 ## Which one has the tea.
var tried := false ## They change places behind the player's back.

var _wait := 0.0


func _ready() -> void:
	remember()
	for i: int in 2:
		var at := Vector3((i - 0.5) * 0.14, 0, 0.02 if i == 0 else -0.03)
		var mug: Array[Array] = [
			[Ironwork.spun([Vector2(0, 0), Vector2(0.034, 0), Vector2(0.037, 0.004), Vector2(0.037, 0.085), Vector2(0.034, 0.087), Vector2(0.032, 0.083), Vector2(0.032, 0.008), Vector2(0, 0.008)], "#e9e4d6 r0.25"), Vector3.ZERO],
			[Shapes.tube(PackedVector3Array([Vector3(0.035, 0.07, 0), Vector3(0.056, 0.066, 0), Vector3(0.06, 0.045, 0), Vector3(0.054, 0.026, 0), Vector3(0.035, 0.02, 0)]), 0.0045, Blocks.material("#e9e4d6 r0.25"), 8), Vector3.ZERO],
			[Blocks.cylinder_mesh(Vector3(0.064, 0.003, 0.064), "#c9b48c r0.3"), Vector3(0, 0.07, 0)],
		]
		part(Ironwork.join(mug, "lib_bindery_mug"), at).rotation.y = 0.5 - i * 1.4
		handle("A white mug", Vector3(0.12, 0.13, 0.12), at + Vector3(0, 0.06, 0), _try.bind(i))
	set_process(false)


func _try(player: Player, i: int) -> void:
	var library := Lanthorn.of(self)
	var shop := LibBinderyJob.shop(self)
	if i == tea:
		Captions.say(self, "Tea. Cold, and strong enough to bind with." if tried else "Tea. Cold since Tuesday, but tea.", 3.0)
	elif library != null and bool(shop.get("found", false)) and not bool(shop.get("paid", false)):
		shop["paid"] = true
		var coin := Held.new(&"bindery_dollar", "Sticky silver dollar", Vector3(0.05, 0.02, 0.05))
		var disk := MeshInstance3D.new()
		disk.mesh = Ironwork.spun([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.019, 0.0012), Vector2(0.018, 0.0025), Vector2(0, 0.0022)], "#c4c6c8 r0.25 m0.9", 28)
		coin.add_child(disk)
		coin.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0, 0.2)), Vector3(0.1, -0.12, -0.3))
		Hands.of(player).take(coin)
		Captions.say(self, "Paste, to the elbow. And at the bottom, a silver dollar.", 3.5)
	else:
		Captions.say(self, "Paste. It is always the other one.", 3.0)
	sound("lib_bindery_sort_0", Vector3(0, 0.05, 0), -12.0, 0.7)
	tried = true
	_wait = 0.0
	set_process(true)


## Once nobody can see them.
func _process(delta: float) -> void:
	var library := Lanthorn.of(self)
	if library == null or library.is_watched(to_global(Vector3(0, 0.05, 0))):
		_wait = 0.0
		return
	_wait += delta
	if _wait > 2.0:
		tea = 1 - tea
		set_process(false)


func capture() -> Dictionary:
	return {"tea": tea, "tried": tried}


func restore(state: Dictionary) -> void:
	tea = int(state.get("tea", 0))
	tried = bool(state.get("tried", false))
