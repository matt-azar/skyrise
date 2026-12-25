class_name LullBackProp
extends Prop
## What the props of the band room and the dressing room share.


func club() -> Lull:
	return Lull.of(self)


func say(text: String, seconds := 0.0) -> void:
	Captions.say(self, text, seconds)


func after(seconds: float) -> Signal:
	return get_tree().create_timer(seconds, false).timeout


## Draws what was gathered as one mesh.
func put(made: BowlingAssembly, parent: Node3D = self, at := Vector3.ZERO) -> MeshInstance3D:
	return part(made.build(), at, parent)


## Something to look at, with a few things to say about it, one after another, or none.
func look(prompt: String, size: Vector3, at: Vector3, lines: Array, parent: Node3D = self, noise := "", loud := -12.0) -> Interactable:
	var told: Array[int] = [0]
	return handle(prompt, size, at, func(_player: Player) -> void:
		if not noise.is_empty():
			sound(noise, to_local(parent.to_global(at)), loud, randf_range(0.95, 1.05))
		if not lines.is_empty():
			say(String(lines[told[0] % lines.size()]))
		told[0] += 1, parent)


## A door, lid, drawer or blind. `pose` gets 0 for shut to 1 for open.
func opener(shut: String, opened: String, size: Vector3, at: Vector3, parent: Node3D, pose: Callable, noises: Array[String] = [], seconds := 0.5) -> LullBackOpener:
	var made := LullBackOpener.new()
	made.words = [shut, opened]
	made.noises = noises
	made.seconds = seconds
	made.pose = pose
	made.home = self
	made.position = at
	parent.add_child(made)
	Blocks.add_shape(made, "Shape", size, Vector3.ZERO)
	made.turn(false, true)
	return made


## Which of these openers are open, for `capture`.
func open_ones(which: Array[LullBackOpener]) -> Array:
	return which.map(func(one: LullBackOpener) -> bool: return one.is_open)


func open_again(which: Array[LullBackOpener], state: Variant) -> void:
	if state is Array:
		for i: int in mini(which.size(), (state as Array).size()):
			which[i].turn(bool(state[i]), true)
