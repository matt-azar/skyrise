extends PenthouseTerraceProp
## A small electric kiln. It takes one wet pot and chooses the glaze itself.

const SECONDS := 14.0
const DOOR := Vector3(-0.24, 0.72, 0.31)
const INSIDE := Vector3(0, 0.5, 0.02)

var _hinge: Node3D
var _handle: Interactable
var _rings: Array = []
var _glaze := -1
var _left := 0.0
var _piece: MeshInstance3D
var _glow: OmniLight3D
var _window: StandardMaterial3D


func _ready() -> void:
	remember()
	_hinge = pivot(DOOR)
	rounded(Vector3(0.48, 0.52, 0.05), 0.012, Vector3(0.24, 0, 0), "#26352f r0.4 m0.3", _hinge)
	cylinder(0.052, 0.012, Vector3(0.24, 0.05, 0.026), "pent_brass", _hinge).rotation.x = PI / 2.0
	var eye := cylinder(0.036, 0.004, Vector3(0.24, 0.05, 0.032), "#120a06 r0.1", _hinge)
	eye.rotation.x = PI / 2.0
	_window = StandardMaterial3D.new()
	_window.albedo_color = Color(0.06, 0.035, 0.02)
	_window.roughness = 0.1
	_window.emission = Color(1.0, 0.36, 0.08)
	eye.material_override = _window
	tube([Vector3(0.42, -0.1, 0.03), Vector3(0.42, -0.09, 0.06), Vector3(0.42, 0.09, 0.06), Vector3(0.42, 0.1, 0.03)], 0.008, "pent_brass", _hinge)
	_glow = lamp(Vector3(0, 0.77, 0.45), Color("ff7a30"), 0.0, 1.8)
	_handle = handle("", Vector3(0.5, 0.54, 0.12), Vector3(0, 0.72, 0.33), func(player: Player) -> void: _use(player))
	_describe()


func capture() -> Variant:
	return {"rings": _rings, "glaze": _glaze}


## Whatever was in the fire is done by the next visit.
func restore(state: Variant) -> void:
	_rings = state.rings
	_glaze = int(state.glaze)
	_left = 0.0
	_show_piece()
	_describe()


func is_firing() -> bool:
	return _left > 0.0


func _use(player: Player) -> void:
	var held := Hands.carried(self)
	if _left > 0.0:
		Captions.say(self, "Not yet. It is orange in there.")
	elif not _rings.is_empty():
		_swing(true)
		Hands.of(player).take(PenthousePot.held(_rings, _glaze))
		_rings = []
		_show_piece()
		get_tree().create_timer(1.2, false).timeout.connect(_swing.bind(false))
	elif held != null and held.id == &"pot" and int(held.data.glaze) < 0:
		_rings = held.data.rings
		_glaze = randi() % PenthousePot.GLAZES.size()
		Hands.of(player).discard()
		_swing(true)
		_show_piece()
		await get_tree().create_timer(0.9, false).timeout
		_swing(false)
		await get_tree().create_timer(0.5, false).timeout
		_left = SECONDS
		fact("terrace_kiln")
		sound("penthouse_terrace_kiln", INSIDE, -4.0)
	else:
		Captions.say(self, "Cold, and swept clean." if held == null or held.id != &"pot" else "That one has been through already.")
	_describe()


func _swing(open: bool) -> void:
	if not is_inside_tree():
		return
	sound("door_open" if open else "door_close", DOOR, -10.0, 0.8)
	create_tween().tween_property(_hinge, "rotation:y", -1.9 if open else 0.0, 0.5).set_trans(Tween.TRANS_SINE)


func _show_piece() -> void:
	if _piece != null:
		_piece.queue_free()
		_piece = null
	if not _rings.is_empty():
		_piece = PenthousePot.piece(_rings, -1)
		_piece.position = INSIDE
		add_child(_piece)


func _describe() -> void:
	if _left > 0.0:
		_handle.prompt = "Look into the kiln"
	elif not _rings.is_empty():
		_handle.prompt = "Take the pot out"
	else:
		_handle.prompt = "Fire the pot" if is_inside_tree() and Hands.has(self, "pot") else "Look into the kiln"


func _process(delta: float) -> void:
	if _left > 0.0:
		_left -= delta
		var heat := sin(PI * clampf(_left / SECONDS, 0.0, 1.0))
		_window.emission_enabled = _left > 0.0
		_window.emission_energy_multiplier = 5.0 * heat
		_glow.light_energy = 0.9 * heat
		if _left <= 0.0:
			sound("order_bell", INSIDE, -14.0, 0.7)
			_describe()
	elif near(3.0):
		_describe()
