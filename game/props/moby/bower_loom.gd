class_name MobyBowerLoom
extends Prop
## A loom for sword-mats. The warp is necessity, the shuttle free will, and the
## sword chance: the weaver chooses where the figure begins and ends and in what
## yarn, and has no say in how it is struck. Left alone, it goes on by itself.

const ROWS := 48
const WIDE := 1.36
const FOOT := Vector3(0, 0.655, 0.205)
const HEAD := Vector3(0, 1.785, -0.165)
const YARNS: Array[Color] = [Color("b7a277"), Color("3f5f2a"), Color("8a3a2a"), Color("e6dcc2"), Color("2f4a5e")]
const NAMES: Array[String] = ["marline", "green", "red", "white", "blue"]
const ALONE := 9.0 ## Seconds for each row that it weaves by itself.
const SAYINGS: Dictionary[int, String] = {
	1: "“The straight warp of necessity, not to be swerved from its ultimate course”",
	3: "“free will still free to ply her shuttle between given threads”",
	6: "“and chance, though restrained in its play within the right lines of necessity”",
	10: "“chance by turns rules either, and has the last featuring blow at events.”",
	24: "“it seemed as if this were the Loom of Time, and I myself were a shuttle”",
}

## Each row: ground, figure, how it was struck, from, to. The last three are 0 to 1.
var rows: Array[Array] = []
## Rows of the finished mat on the line behind.
var finished: Array[Array] = []
var mats := 0
var figure := 2
var middle := 0.5
var wide := 0.2

var _station: PropStation
var _cloth: ShaderMaterial
var _hung: ShaderMaterial
var _hung_mesh: MeshInstance3D
var _shuttle: MeshInstance3D
var _sword: MeshInstance3D
var _rolls: Array[MeshInstance3D] = []
var _busy := false
var _side := 1.0
var _thrown := 0 # By the player, this visit


func _ready() -> void:
	remember()
	MobyBower.add(self, "green/loom", MobyBower.timber())
	_cloth = _sheet(FOOT, HEAD)
	_shuttle = MobyBower.add(self, "green/shuttle", MobyBower.timber(0.12))
	_sword = MobyBower.add(self, "green/sword", MobyBower.timber(0.12))
	# The last mat finished hangs over a bar beside it.
	for x: float in [-2.42, -1.12]:
		cylinder(0.025, 1.9, Vector3(x, 0.95, -0.42), "#5a4630 r0.8")
	cylinder(0.022, 1.5, Vector3(-1.77, 1.86, -0.42), "#6a5238 r0.8").rotation.z = PI / 2.0
	for i: int in 5:
		var roll := cylinder(0.055, 1.0, Vector3(1.12 + 0.12 * (i % 3) + (0.06 if i > 2 else 0.0), 0.055 + (0.095 if i > 2 else 0.0), 0.0), "#%s r0.95" % YARNS[[1, 0, 2, 3, 1][i]].darkened(0.2).to_html(false))
		roll.rotation.x = PI / 2.0
		_rolls.append(roll)
	_station = station("Weave", "", Vector3(1.5, 1.2, 0.5), Vector3(0, 1.2, 0.12), Vector3(0, 1.62, 1.0), Vector3(0, 1.18, 0))
	_station.field_of_view = 62.0
	_station.began.connect(_begin)
	_station.finished.connect(_rest)
	_station.pressed.connect(_on_pressed)
	for i: int in 14: # It had begun before anyone came.
		rows.append(_own_row(i))
	for i: int in ROWS:
		finished.append(_own_row(i))
	_hung = _sheet(Vector3(-1.77, 0.72, -0.38), Vector3(-1.77, 1.86, -0.40), 1.12)
	_draw()
	_rest()
	MobyBower.every(self, ALONE, _alone)


func _sheet(from: Vector3, to: Vector3, width := WIDE) -> ShaderMaterial:
	var quad := QuadMesh.new()
	quad.size = Vector2(width, from.distance_to(to))
	var node := part(quad, (from + to) / 2.0)
	node.rotation.x = -atan2(from.z - to.z, to.y - from.y)
	var made := MobyBower.sunny("cloth", self, {"count": float(ROWS), "yarns": PackedColorArray(YARNS)})
	node.material_override = made
	if _cloth != null:
		_hung_mesh = node
	return made


## The whale it weaves when nobody tells it what to weave: one that leaps, flukes
## first from the bottom of the mat.
static func _own_row(i: int) -> Array:
	var t := (i - 7) / 34.0
	if t < 0.0 or t > 1.0:
		return [1, 1, _chance(i), 0.0, 0.0]
	var half := 0.0
	if t < 0.16:
		half = lerpf(0.17, 0.035, smoothstep(0.02, 0.16, t))
	else:
		half = 0.035 + 0.075 * smoothstep(0.16, 0.62, t) * (1.0 if t < 0.95 else 0.8)
		if t > 0.56 and t < 0.66: # The fins
			half += 0.055 * (1.0 - absf(t - 0.58) / 0.08)
	var at := 0.40 + 0.20 * t - 0.05 * sin(t * PI)
	return [1, 3, _chance(i), at - half, at + half]


static func _chance(i: int) -> float:
	return 0.5 + 0.22 * sin(i * 12.9898) * cos(i * 4.1)


func _begin() -> void:
	_thrown = 0
	_describe()
	_pass(0.0)


func _describe() -> void:
	_station.say_hint("[A] [D]  Move the figure      [W] [S]  Wider, narrower      [Q]  Yarn: %s      [Space]  Throw the shuttle" % NAMES[figure])
	_cloth.set_shader_parameter(&"next_row", Vector4(middle - wide / 2.0, middle + wide / 2.0, figure, 0) if _station.in_use() else Vector4(-1, -1, 0, 0))


func _on_pressed(event: InputEvent) -> void:
	var step := 0.045
	if event.is_action_pressed(&"left", true):
		middle -= step
	elif event.is_action_pressed(&"right", true):
		middle += step
	elif event.is_action_pressed(&"forward", true):
		wide += step
	elif event.is_action_pressed(&"back", true):
		wide -= step
	elif event.is_action_pressed(&"extra"):
		figure = (figure + 1) % YARNS.size()
		sound("moby_bower_yarn", FOOT, -16.0, 1.0 + 0.05 * figure)
	elif event.is_action_pressed(&"fire") and _station._armed:
		weave()
		return
	else:
		return
	wide = clampf(wide, 0.0, 1.0)
	middle = clampf(middle, 0.0, 1.0)
	_describe()


## Throws the shuttle across with what has been chosen. Chance has the last blow.
func weave() -> void:
	if _busy:
		return
	_busy = true
	if rows.size() >= ROWS:
		_cut_off()
	var struck := clampf(randfn(0.5, 0.26), 0.0, 1.0)
	var at := _row_at(rows.size())
	sound("moby_bower_shuttle", at, -8.0, randf_range(0.93, 1.07))
	var fly := create_tween()
	fly.tween_method(func(t: float) -> void: _shuttle.position = at + Vector3(lerpf(-_side, _side, t) * 0.78, 0.0, 0.05 + 0.02 * sin(t * PI)), 0.0, 1.0, 0.34)
	_side = -_side
	await fly.finished
	if not is_inside_tree():
		return
	rows.append([1, figure, struck, middle - wide / 2.0, middle + wide / 2.0])
	_draw()
	var slant := (struck - 0.5) * 0.16
	_sword.rotation = Vector3(0, 0, slant)
	var strike := create_tween()
	strike.tween_property(_sword, "position", at + Vector3(0, 0.13, 0.06), 0.10)
	strike.tween_property(_sword, "position", at + Vector3(0, 0.02, 0.05), 0.07).set_ease(Tween.EASE_IN)
	await strike.finished
	if not is_inside_tree():
		return
	sound("moby_bower_sword", at, -5.0 - 5.0 * absf(struck - 0.5), 0.9 + 0.3 * absf(struck - 0.5))
	_busy = false
	_thrown += 1
	if SAYINGS.has(_thrown):
		Captions.say(self, SAYINGS[_thrown], 5.0)
	if rows.size() >= ROWS:
		_cut_off()
		Captions.say(self, "The mat is done. It hangs beside the loom, and the warp is already strung for the next.", 5.0)
		fact("moby_bower_mat")
	_describe()
	if not _station.in_use():
		_rest()


func _row_at(row: int) -> Vector3:
	return FOOT.lerp(HEAD, (row + 0.5) / ROWS)


func _cut_off() -> void:
	finished = rows.duplicate(true)
	rows.clear()
	mats += 1
	_draw()


## The weaver-god, he weaves, but only when he has the place to himself.
func _alone() -> void:
	if _busy or _station.in_use() or MobyBower.is_watched(self, to_global(Vector3(0, 1.2, 0))):
		return
	if rows.size() >= ROWS:
		_cut_off()
	rows.append(_own_row(rows.size()))
	_draw()
	_side = -_side
	_rest()
	if MobyBower.away(self) < 12.0:
		sound("moby_bower_shuttle", FOOT, -20.0, 0.95)
		sound("moby_bower_sword", FOOT, -19.0, 0.92)


## Where the shuttle and the sword lie between throws.
func _rest() -> void:
	var at := _row_at(mini(rows.size(), ROWS - 1))
	_shuttle.position = at + Vector3(0.52 * _side, 0.03, 0.045)
	_sword.position = Vector3(0.1, 0.70, 0.235)
	_sword.rotation = Vector3.ZERO
	_describe()


func _pass(_delta: float) -> void:
	_shuttle.position = _row_at(mini(rows.size(), ROWS - 1)) + Vector3(-0.72 * _side, 0.0, 0.05)


func _draw() -> void:
	_show(_cloth, rows)
	_show(_hung, finished)
	for i: int in _rolls.size():
		_rolls[i].visible = i < 2 + mats


func _show(cloth: ShaderMaterial, what: Array[Array]) -> void:
	var image := Image.create_empty(2, ROWS, false, Image.FORMAT_RGBA8)
	for i: int in what.size():
		image.set_pixel(0, i, Color(float(what[i][0]) / 255.0, float(what[i][1]) / 255.0, what[i][2]))
		image.set_pixel(1, i, Color(clampf(what[i][3], 0, 1), clampf(what[i][4], 0, 1), 0))
	cloth.set_shader_parameter(&"rows", ImageTexture.create_from_image(image))
	cloth.set_shader_parameter(&"woven", float(what.size()))


func capture() -> Dictionary:
	return {"rows": rows, "finished": finished, "mats": mats, "figure": figure}


func restore(state: Dictionary) -> void:
	rows.assign(_read(state.get("rows", rows)))
	finished.assign(_read(state.get("finished", finished)))
	mats = int(state.get("mats", mats))
	figure = clampi(int(state.get("figure", figure)), 0, YARNS.size() - 1)
	_draw()
	_rest()


static func _read(saved: Array) -> Array:
	return saved.slice(0, ROWS).map(func(row: Array) -> Array: return [int(row[0]), int(row[1]), float(row[2]), float(row[3]), float(row[4])])
