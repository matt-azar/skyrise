extends Prop
## Two white mugs. One is paste and one is tea. They never agree on which.

var tea := 0 ## Which one has the tea.
var tried := false ## They change places behind the player's back.

var _wait := 0.0


func _ready() -> void:
	remember()
	for i: int in 2:
		var at := Vector3((i - 0.5) * 0.14, 0, 0.02 if i == 0 else -0.03)
		var mug := pivot(at)
		mug.rotation.y = 0.5 - i * 1.4
		part(LibThings.mesh("mug", "Mug"), Vector3.ZERO, mug)
		cylinder(0.0325, 0.003, Vector3(0, 0.0715, 0), "#c9b48c r0.3", mug)
		handle("Try the mug", Vector3(0.12, 0.13, 0.12), at + Vector3(0, 0.06, 0), _try.bind(i))
	set_process(false)


func _try(player: Player, i: int) -> void:
	var library := Lanthorn.of(self)
	var shop := LibBinderyJob.shop(self)
	if i == tea:
		Captions.say(self, "This mug has cold tea in it." if tried else "This mug has cold tea in it.", 3.0)
	elif library != null and bool(shop.get("found", false)) and not bool(shop.get("paid", false)):
		shop["paid"] = true
		var coin := Held.new(&"bindery_dollar", "Sticky silver dollar", Vector3(0.05, 0.02, 0.05))
		var disk := MeshInstance3D.new()
		disk.mesh = Ironwork.spun([Vector2(0, 0), Vector2(0.018, 0), Vector2(0.019, 0.0012), Vector2(0.018, 0.0025), Vector2(0, 0.0022)], "#c4c6c8 r0.25 m0.9", 28)
		coin.add_child(disk)
		coin.pose = Transform3D(Basis.from_euler(Vector3(1.1, 0, 0.2)), Vector3(0.1, -0.12, -0.3))
		Hands.of(player).take(coin)
		Captions.say(self, "There is a silver dollar under the paste.", 3.5)
	else:
		Captions.say(self, "This mug has paste in it.", 3.0)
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
