extends Prop
## Three handles, three flavors. Each pull draws half a cup, and they may be mixed.

const FLAVORS: Array[Array] = [["Comet Cola", "#3a1c10"], ["Orange Halo", "#d9782a"], ["Birch beer", "#8c3a2c"]]
const SECONDS := 1.5

var cup: PierFoodCup

var _handles: Array[Node3D] = []
var _uses: Array[Interactable] = []
var _take: Interactable
var _stream: MeshInstance3D
var _pouring := -1
var _left := 0.0
var _mixed: Array[int] = []
var _from := 0.0
var _hiss: AudioStreamPlayer3D


func _ready() -> void:
	for i: int in 3:
		var x := 0.26 * (i - 1)
		var lever := pivot(Vector3(x, 1.265, -0.265))
		var made := BowlingAssembly.new()
		made.tube([Vector3.ZERO, Vector3(0, 0.05, 0.004), Vector3(0, 0.075, 0.01)], 0.006, PierFood.STEEL)
		made.lathe([Vector2(0, 0), Vector2(0.011, 0.002), Vector2(0.017, 0.045), Vector2(0.012, 0.075), Vector2(0, 0.08)], Vector3(0, 0.065, 0.01), String(FLAVORS[i][1]) + " r0.35")
		part(made.build(), Vector3.ZERO, lever)
		_handles.append(lever)
		_uses.append(handle("Draw a " + String(FLAVORS[i][0]).to_lower() if i > 1 else "Draw a " + String(FLAVORS[i][0]), Vector3(0.18, 0.24, 0.12), Vector3(x, 1.29, -0.22), _pull.bind(i)))
	_take = handle("Take the soda", Vector3(0.16, 0.18, 0.14), Vector3(0, 1.08, -0.2), _take_cup)
	_take.enabled = false
	_stream = cylinder(0.004, 1.0, Vector3.ZERO, "#ffffff r0.2")
	_stream.hide()
	_hiss = loop("loop_pour", Vector3(0, 1.1, -0.2), -12.0, 8.0)
	set_process(false)
	PierFood.small(self, 7.0)


func _pull(_player: Player, which: int) -> void:
	if _pouring >= 0:
		return
	if cup == null:
		cup = PierFoodCup.make(false, "#4b7f79 r0.75")
		add_child(cup)
		_mixed.clear()
	elif cup.level > 0.9:
		Captions.say(self, "It's full to the brim.", 2.0)
		return
	var x := 0.26 * (which - 1)
	cup.position = Vector3(x, 1.012, -0.22)
	_take.position.x = x
	_take.enabled = false
	_pouring = which
	_left = SECONDS + 0.5
	_from = cup.level
	if not which in _mixed:
		_mixed.append(which)
	sound("pier_food_spit", _handles[which].position, -7.0, randf_range(0.9, 1.1))
	create_tween().tween_property(_handles[which], "rotation:x", 0.6, 0.12)
	set_process(true)


func _process(delta: float) -> void:
	_left -= delta
	var flowing := _left < SECONDS and _left > 0.0 # It spits once before it runs.
	_stream.visible = flowing
	if flowing:
		if not _hiss.playing:
			_hiss.play()
		var color := Color(String(FLAVORS[_pouring][1]))
		cup.pour(minf(delta / SECONDS * 0.47, maxf(_from + 0.47 - cup.level, 0.0)), color, 0.9)
		var low := cup.position.y + 0.01 + 0.11 * cup.level
		_stream.position = Vector3(cup.position.x, (1.165 + low) / 2.0, cup.position.z)
		_stream.scale.y = 1.165 - low
		_stream.material_override = Blocks.material(String(FLAVORS[_pouring][1]) + " r0.35")
	elif _left <= 0.0:
		_hiss.stop()
		create_tween().tween_property(_handles[_pouring], "rotation:x", 0.0, 0.2)
		_pouring = -1
		cup.show_level(cup.level, 0.35)
		_take.enabled = true
		_take.prompt = "Take the soda" if cup.level > 0.9 else "Take half a soda"
		set_process(false)


func _take_cup(player: Player) -> void:
	if cup == null or _pouring >= 0:
		return
	var made := cup
	cup = null
	remove_child(made)
	_take.enabled = false
	var title := String(FLAVORS[_mixed[0]][0]) if _mixed.size() == 1 else "A bit of everything" if _mixed.size() == 3 else "Mixed soda"
	Hands.of(player).take(made.serve(title, 5, "Flat for sixty years, and then it wasn't." if _mixed.size() == 1 else "You were not the first to try that."))
	fact("pier_soda")
