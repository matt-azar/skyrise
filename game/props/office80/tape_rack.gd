extends Prop
## Reels on hooks. Take one to a tape drive, or hang it up again.

const ACROSS := 3
const COLUMN := 0.284
const ROW_HEIGHTS: Array[float] = [1.555, 1.255, 0.955]

## The reels that belong here, with a comma between them. Empty means all.
@export var reels := ""

var _hooks: Array[String] = []
var _shown: Array[Node3D] = []
var _handles: Array[Interactable] = []


func _ready() -> void:
	add_to_group(&"office80_tape_racks")
	for id: String in (reels.split(",", false) if not reels.is_empty() else PackedStringArray(Office80Tessera.reels().keys())):
		if Office80Tessera.reels().has(id.strip_edges()) and _hooks.size() < ACROSS * ROW_HEIGHTS.size():
			_hooks.append(id.strip_edges())
	_hooks.resize(ACROSS * ROW_HEIGHTS.size())
	words("TAPES.  RETURN TO THE SAME HOOK.", 0.03, Vector3(0, 1.725, 0.0195), Color("e6dcc0"), "sign")
	for i: int in _hooks.size():
		var at := _place(i)
		cylinder(0.012, 0.06, at + Vector3(0, 0, -0.03), "chrome").rotation.x = PI / 2.0
		_shown.append(null)
		var hook := i
		_handles.append(handle("", Vector3(0.265, 0.265, 0.05), at, func(player: Player) -> void: _use(player, hook)))
		_show_hook(i)
	remember()
	FloorManager.when_complete(_leave_out_mounted)


func capture() -> Array:
	return _hooks.duplicate()


## Reels that were set down elsewhere come home. Those on a drive stay there.
func restore(saved: Array) -> void:
	var home := _hooks.duplicate()
	for i: int in mini(saved.size(), _hooks.size()):
		_hooks[i] = String(saved[i]) if Office80Tessera.reels().has(String(saved[i])) else ""
	FloorManager.when_complete(_bring_home.bind(home)) # Let the drives remember theirs first.


func _bring_home(home: Array[String]) -> void:
	for id: String in home:
		if id.is_empty() or id in _hooks or Office80Reel.carried(self) == id or _on_a_drive(id):
			continue
		_hooks[_hooks.find("")] = id
	for i: int in _hooks.size():
		_show_hook(i)


## A drive may start with a reel that also has a hook here.
func _leave_out_mounted() -> void:
	for i: int in _hooks.size():
		if not _hooks[i].is_empty() and _on_a_drive(_hooks[i]):
			_hooks[i] = ""
			_show_hook(i)


func _on_a_drive(id: String) -> bool:
	return get_tree().get_nodes_in_group(&"office80_tape_drives").any(func(drive: Node) -> bool: return drive.get(&"reel") == id)


func _place(i: int) -> Vector3:
	return Vector3((i % ACROSS - 1) * COLUMN, ROW_HEIGHTS[floori(float(i) / ACROSS)], -0.085)


func _show_hook(i: int) -> void:
	if _shown[i] != null:
		_shown[i].queue_free()
		_shown[i] = null
	if not _hooks[i].is_empty():
		_shown[i] = Office80Reel.make(_hooks[i])
		_shown[i].position = _place(i)
		add_child(_shown[i])
	_handles[i].prompt = "Hang the reel here" if _hooks[i].is_empty() else "Take the %s" % Office80Reel.title(_hooks[i])


func _use(player: Player, i: int) -> void:
	var offered := Office80Reel.carried(self)
	var there := _hooks[i]
	if there.is_empty() and offered.is_empty():
		return
	if not offered.is_empty():
		Hands.of(player).discard()
	_hooks[i] = offered
	_show_hook(i)
	if not there.is_empty():
		Hands.of(player).take(Office80Reel.held(there))
	sound("office80_cabinet_latch", _place(i), -15.0, 1.6)
