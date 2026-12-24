class_name HauntedUrns
extends HauntedProp
## Eight urns in a wall, fired to eight notes. The score is carved above them.
## Played through, a stone that was never mortared slides out.

const NUMERALS: Array[String] = ["I", "II", "III", "IV", "V", "VI", "VII", "VIII"]
const STEPS: Array[int] = [0, 2, 4, 5, 7, 9, 11, 12]
## The first line of the Dies Irae, in the public domain since about 1250.
const TUNE: Array[int] = [3, 2, 3, 1, 2, 0, 1, 1]
const PITCH := 0.5 # Meters from one urn to the next.
const DRAWER := Vector3(1.55, 0.34, 0.36)

var played: Array[int] = []
var is_open := false

var _urns: Array[Node3D] = []
var _stone: Node3D
var _deed: Document


func _ready() -> void:
	remember()
	var names: Array = HauntedTomb.written().urns
	for i: int in 8:
		var x := (i - 3.5) * PITCH
		var urn := pivot(Vector3(x, 1.02, 0.17))
		var fat := 1.0 + 0.16 * sin(i * 1.9)
		lathe([Vector2(0, 0), Vector2(0.05, 0), Vector2(0.056, 0.012), Vector2(0.036, 0.03), Vector2(0.075 * fat, 0.1), Vector2(0.092 * fat, 0.17),
				Vector2(0.075 * fat, 0.235), Vector2(0.042, 0.262), Vector2(0.056, 0.276), Vector2(0.05, 0.29), Vector2(0.02, 0.318), Vector2(0.02, 0.335), Vector2(0.012, 0.35), Vector2(0, 0.352)],
				Vector3.ZERO, ["#7a4a38 r0.45", "#3c4a48 r0.35", "#8a7a60 r0.5", "#2e2a30 r0.3"][i % 4], urn)
		_urns.append(urn)
		words(NUMERALS[i], 0.06, Vector3(x, 0.93, 0.325), HauntedTomb.GILT, "serif_bold").shaded = true
		handle("Ring %s" % names[i], Vector3(0.36, 0.42, 0.24), Vector3(x, 1.2, 0.24), func(_by: Player) -> void: ring(i))
	var score := PackedStringArray()
	for note: int in TUNE:
		score.append(NUMERALS[note])
	words("RING FOR THE FAMILY", 0.062, Vector3(0, 2.06, 0.05), HauntedTomb.GILT, "serif_bold").shaded = true
	words("  ".join(score), 0.085, Vector3(0, 1.95, 0.05), HauntedTomb.GILT, "serif_bold").shaded = true
	words("slowly, as if one had the time", 0.042, Vector3(0, 1.865, 0.05), HauntedTomb.GILT, "serif").shaded = true
	_stone = pivot(DRAWER)
	rounded(Vector3(0.62, 0.36, 0.3), 0.012, Vector3(0, 0, -0.15), "haunted_stone", _stone)
	_set_open(false, true)


func capture() -> Variant:
	return is_open


func restore(state: Variant) -> void:
	_set_open(bool(state), true)


func ring(i: int) -> void:
	sound("haunted_under_chime", _urns[i].position, -2.0, pow(2.0, STEPS[i] / 12.0))
	var sway := _urns[i].create_tween()
	sway.tween_property(_urns[i], ^"rotation:z", 0.05, 0.06)
	sway.tween_property(_urns[i], ^"rotation:z", 0.0, 0.9).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	played.append(i)
	if played.size() > TUNE.size():
		played.remove_at(0)
	if played == TUNE and not is_open:
		await get_tree().create_timer(1.2).timeout
		_set_open(true)
		fact("haunted_urns")


func _set_open(now: bool, at_once := false) -> void:
	is_open = now
	var to := DRAWER - Vector3(0, 0.0 if not now else 0.4, 0.0)
	if now and _deed == null:
		_deed = Document.new()
		_deed.name = "Deed"
		_deed.text = "haunted_under/deed"
		_deed.lying = false
		_deed.position = Vector3(DRAWER.x, DRAWER.y + 0.02, 0.12)
		_deed.rotation.x = -0.2
		add_child(_deed)
	if at_once or not is_inside_tree():
		_stone.position = to
		return
	sound("haunted_under_sink", DRAWER, -5.0, 1.2)
	create_tween().tween_property(_stone, ^"position", to, 2.6).set_trans(Tween.TRANS_SINE)
	var house := HauntedHouse.of(self)
	if house != null:
		house.gutter(global_position, 8.0, 3.0)
