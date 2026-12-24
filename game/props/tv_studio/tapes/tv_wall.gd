extends Prop
## Three sets on the wall, so the boss could watch all the networks. Each has a
## channel knob, and the remote works the one you point it at.

const GROUP := &"tv_boss_wall"
const STEP := 1.25

var channels: Array[String] = ["program", "vtr", "dish"]

var _screens: Array[TvScreen] = []
var _tags: Array[Label3D] = []
var _until := 0.0


func _ready() -> void:
	remember()
	add_to_group(GROUP)
	for i: int in 3:
		var x := (i - 1) * STEP
		var screen := TvScreen.make(StringName(channels[i]), Vector2(0.96, 0.54))
		screen.position = Vector3(x, 0.4, 0.152)
		add_child(screen)
		_screens.append(screen)
		_tags.append(words("", 0.05, Vector3(x, 0.61, 0.156), Color("#8aff9a"), "terminal"))
		handle("Change the channel", Vector3(1.05, 0.66, 0.1), Vector3(x, 0.4, 0.15), func(_player: Player) -> void: change(i))
	_show()
	_until = 0.0


func capture() -> Variant:
	return channels


func restore(state: Variant) -> void:
	for i: int in 3:
		channels[i] = String((state as Array)[i])
	_show()


## The set nearest to where the player looks, or -1.
func pointed_at(by: Player) -> int:
	var best := -1
	var closest := 0.75
	for i: int in 3:
		var way := (_screens[i].global_position - by.camera.global_position).normalized()
		var match_up := way.dot(-by.camera.global_basis.z)
		if match_up > closest:
			closest = match_up
			best = i
	return best


func change(which: int) -> void:
	var choices: Array[StringName] = [&"program"]
	choices.append_array(TvNet.of(self).sources())
	channels[which] = String(choices[(choices.find(StringName(channels[which])) + 1) % choices.size()])
	sound("tv_clunk", _screens[which].position, -10.0, 1.5)
	_show()
	_until = 3.0


func _process(delta: float) -> void:
	_until -= delta
	for tag: Label3D in _tags:
		tag.visible = _until > 0.0


func _show() -> void:
	for i: int in 3:
		_screens[i].source = StringName(channels[i])
		_tags[i].text = TvNet.of(self).title(StringName(channels[i])).to_upper()
