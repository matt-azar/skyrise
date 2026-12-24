class_name RestPastryBirthday
extends Prop
## A birthday cake for table 7. There is room for a name, and no name. Its candles go out
## by themselves once nobody is looking, all at one breath.

const CANDLES := 7
const TOP := 0.21
const WAIT := 6.0

var lit := false
var wishes := 0

var _flames: Array[MeshInstance3D] = []
var _handle: Interactable
var _turn := 0


func _ready() -> void:
	remember()
	lathe([Vector2(0, 0), Vector2(0.08, 0), Vector2(0.082, 0.008), Vector2(0.022, 0.03), Vector2(0.016, 0.07), Vector2(0.04, 0.085), Vector2(0.17, 0.09), Vector2(0.173, 0.096), Vector2(0, 0.092)], Vector3.ZERO, "#efeadd r0.22")
	lathe([Vector2(0, 0), Vector2(0.14, 0), Vector2(0.143, 0.01), Vector2(0.142, 0.105), Vector2(0.132, 0.117), Vector2(0, 0.118)], Vector3(0, 0.092, 0), "#f4c9c2 r0.55")
	for i: int in 12: # Swags of icing.
		var from := TAU * i / 12.0
		var path: Array[Vector3] = []
		for k: int in 7:
			var way := from + TAU / 12.0 * k / 6.0
			path.append(Vector3(cos(way) * 0.144, 0.19 - 0.028 * sin(PI * k / 6.0), sin(way) * 0.144))
		tube(path, 0.004, "#fbf7ee r0.55")
		ball(0.009, path[0], "#fbf7ee r0.55")
		ball(0.009, Vector3(cos(from) * 0.143, 0.1, sin(from) * 0.143), "#fbf7ee r0.55")
	var title := words("Happy Birthday", 0.034, Vector3(0, TOP + 0.002, 0.012), Color("1f6468"), "script")
	title.rotation.x = -PI / 2.0
	# Where the name would be, only the line to write it on.
	tube([Vector3(-0.055, TOP + 0.001, 0.056), Vector3(-0.02, TOP + 0.001, 0.059), Vector3(0.02, TOP + 0.001, 0.055), Vector3(0.055, TOP + 0.001, 0.058)], 0.0013, "#1f6468 r0.5")
	for i: int in CANDLES:
		var way := PI + PI * (i + 0.5) / CANDLES
		var at := Vector3(cos(way) * 0.108, TOP, sin(way) * 0.1)
		cylinder(0.0032, 0.05, at + Vector3.UP * 0.025, "#a9d0c6 r0.5" if i % 2 == 0 else "#fbf7ee r0.5")
		var flame := lathe([Vector2(0, 0), Vector2(0.0042, 0.006), Vector2(0.003, 0.013), Vector2(0, 0.022)], at + Vector3.UP * 0.052, "#ffc65a r1 g3.5")
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_flames.append(flame)
	_handle = handle("", Vector3(0.32, 0.3, 0.32), Vector3(0, 0.15, 0), _use)
	Blocks.light_from_probes(self)
	_show()


func capture() -> Variant:
	return {"lit": lit, "wishes": wishes}


func restore(state: Variant) -> void:
	var was := state as Dictionary
	lit = bool(was.get("lit", false))
	wishes = int(was.get("wishes", 0))
	_show()
	if lit:
		_wait_for_a_wish()


func _use(_player: Player) -> void:
	if lit:
		blow()
		Captions.say(self, "You make a wish. It is somebody's birthday.")
	elif Hands.has(self, "matches"):
		lit = true
		sound("penthouse_kitchen_match", Vector3(0, TOP, 0), -8.0)
		_show()
		_wait_for_a_wish()
	else:
		Captions.say(self, "The candles are warm." if wishes > 0 else "Seven candles, and no name. There are matches in the big table's drawer.")


func blow() -> void:
	lit = false
	_turn += 1
	sound("penthouse_kitchen_blow", Vector3(0, TOP, 0), -8.0)
	_show()


func _wait_for_a_wish() -> void:
	var restaurant := Personne.of(self)
	if restaurant == null:
		return
	_turn += 1
	var turn := _turn
	await get_tree().create_timer(WAIT, false).timeout
	restaurant.when_unseen(self, Vector3(0, TOP, 0), func() -> void:
		if turn == _turn and lit:
			wishes += 1
			blow())


func _show() -> void:
	for flame: MeshInstance3D in _flames:
		flame.visible = lit
	_handle.prompt = "Blow out the candles" if lit else "Birthday cake for table 7"


func _process(_delta: float) -> void:
	if not lit:
		if Hands.has(self, "matches"):
			_handle.prompt = "Light the candles"
		elif _handle.prompt == "Light the candles":
			_show()
