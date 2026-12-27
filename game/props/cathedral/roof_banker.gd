class_name CathedralRoofBanker
extends Prop
## The banker, a mason's bench, where the player carves a stone for the roof. Chips fly where the
## chisel goes, and every stroke stays in the stone. A drawing keeps the hand from going too deep.
## The finished stone is carried up to the empty niche (roof_niche.gd).

const TOP := 0.62
const LEAN := -0.2
const DONE := 0.8
const BIG := 1.25 ## The chisels and the mallet, against life size, so that they read from where the mason stands.
const AIM := Vector3(-0.42, 0.95, 0) ## The chisel's turn: its butt out to the right, so that the stone shows.
const TOOLS: Array[String] = ["the point", "the flat chisel", "the rasp"]
const FRESH := "[A] [D]  Choose a drawing      [Mouse]  Chisel      Hold [Space] or click  Strike      [Q]  Next tool      [Esc]  Step back"
const CUTTING := "[Mouse]  Chisel      Hold [Space] or click  Strike      [Q]  Next tool      [Esc]  Step back"

var stone := CathedralRoofRelief.new()
var tool := 0
var gone := false ## The stone has been taken off the banker.
var spot := Vector2(0.5, 0.5)

var _station: PropStation
var _block: Node3D
var _hand: Node3D
var _chisels: Array[Node3D] = []
var _mallet: Node3D
var _chips: CPUParticles3D
var _take: Interactable
var _along := Vector2.RIGHT
var _wait := 0.0
var _clicking := false
var _touched := false
var _since := 0.0
var _praised := false
var _scrape: AudioStreamPlayer3D


func _ready() -> void:
	remember()
	_put_up()
	_hand = pivot(Vector3.ZERO)
	for kind: int in 3:
		var chisel := part(CathedralRoof.chisel(kind), Vector3.ZERO, _hand)
		chisel.rotation = AIM if kind < 2 else Vector3(-0.12, AIM.y, 0)
		chisel.scale = Vector3(1.7, 1.7, BIG) # Thicker than life, or it reads as a nail.
		_chisels.append(chisel)
	_mallet = pivot(Vector3.ZERO, _hand)
	part(CathedralRoof.mallet(), Vector3.ZERO, _mallet)
	_swing(0.22)
	_chips = CathedralRoof.chips(self, Vector3.ZERO, Vector3(0, 0.5, 1))
	_scrape = loop("loop_cathedral_roof_rasp", Vector3(0, 1, 0), -12.0, 8.0)
	_station = station("Carve the stone", FRESH, Vector3(0.5, 0.5, 0.26), Vector3(0, TOP + 0.25, 0.02), Vector3(0, 1.36, 0.72), Vector3(0, TOP + 0.21, 0))
	_station.field_of_view = 52.0
	_station.began.connect(_begin)
	_station.finished.connect(_finish)
	_station.pressed.connect(_pressed)
	_take = handle("Take the stone up to the roof", Vector3(0.2, 0.2, 0.2), Vector3(-0.42, TOP + 0.1, 0.12), _taken)
	handle("Set up a new block", Vector3(0.5, 0.62, 0.5), Vector3(0.98, 0.3, 0.0), func(_player: Player) -> void: _anew())
	_hand.hide()
	set_process(false)
	_show()


func capture() -> Dictionary:
	return {"stone": stone.pack(), "gone": gone, "tool": tool}


func restore(state: Dictionary) -> void:
	stone.unpack(state.get("stone", {}) as Dictionary)
	tool = clampi(int(state.get("tool", 0)), 0, 2)
	gone = bool(state.get("gone", false))
	_touched = stone.is_touched()
	_praised = stone.progress() >= DONE
	_put_up()
	_show()
	_bring_back.call_deferred()


## A stone that was put down somewhere and left is back here the next time.
func _bring_back() -> void:
	var here := Cathedral.of(self)
	if gone and here != null and not here.memory.get("roof_stone_up", false):
		gone = false
		_show()


func _put_up() -> void:
	if _block != null:
		_block.queue_free()
	_block = stone.body(true, true)
	_block.position = Vector3(0, TOP + 0.03, 0)
	_block.rotation.x = LEAN
	add_child(_block)


func _show() -> void:
	_block.visible = not gone
	_station.enabled = not gone
	_take.enabled = not gone and _praised or gone
	_take.prompt = "Set the stone back on the banker" if gone else "Take the stone up to the roof"


## Where the tool touches, from the prop's origin.
func _touching() -> Vector3:
	var wide := CathedralRoofRelief.WIDE
	return _block.transform * Vector3((spot.x - 0.5) * wide, (1.0 - spot.y) * wide, stone.stands(spot))


func _begin() -> void:
	_clicking = false
	_hand.show()
	_pick(tool)
	_place_hand()
	_station.say_hint(CUTTING if _touched else FRESH)
	if not _touched:
		Captions.say(self, "The drawing: %s." % CathedralRoofRelief.title_of(stone.design).to_lower(), 3.0)
	set_process(true)


func _finish() -> void:
	_hand.hide()
	_scrape.stop()
	set_process(false)
	_praised = _praised or stone.progress() >= DONE
	_show()


func _pressed(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_move((event as InputEventMouseMotion).screen_relative * 0.0011 * Settings.mouse_sensitivity)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		_clicking = event.is_pressed()
	elif event.is_action_pressed(&"extra"):
		_pick((tool + 1) % TOOLS.size())
		sound("cathedral_roof_tool", _touching(), -14.0)
		Captions.say(self, "Tool: %s." % TOOLS[tool], 1.6)
	elif not _touched and event.is_action_pressed(&"left"):
		_choose(-1)
	elif not _touched and event.is_action_pressed(&"right"):
		_choose(1)


func _choose(by: int) -> void:
	var all := CathedralRoofRelief.designs()
	stone.choose(all[wrapi(all.find(stone.design) + by, 0, all.size())])
	stone.draw_on(_block)
	sound("cathedral_roof_chalk", _touching(), -10.0)
	Captions.say(self, "The drawing: %s." % CathedralRoofRelief.title_of(stone.design).to_lower(), 3.0)


func _pick(which: int) -> void:
	tool = which
	for i: int in 3:
		_chisels[i].visible = i == tool
	_mallet.visible = tool < 2


func _move(by: Vector2) -> void:
	var was := spot
	spot = (spot + by).clamp(Vector2.ONE * 0.03, Vector2.ONE * 0.97)
	if (spot - was).length() > 0.0005:
		_along = _along.lerp((spot - was).normalized(), 0.35)


func _process(delta: float) -> void:
	if _touched:
		_move(_station.stick() * delta * 0.42)
	var striking := _station.is_held() or _clicking
	_wait -= delta
	if tool < 2:
		if striking and _wait <= 0.0:
			_wait = 0.13
			strike()
		_swing(0.6 * clampf(_wait / 0.13, 0.0, 1.0) if striking else 0.22)
	else:
		if striking and _wait <= 0.0:
			_wait = 0.03
			_work(stone.cut(spot, _along, 2))
		if striking != _scrape.playing:
			_scrape.playing = striking
	_place_hand()
	_since += delta
	if _since > 0.7:
		_since = 0.0
		if _touched and not _praised and stone.progress() >= DONE:
			_praised = true
			sound("cathedral_roof_done", _touching(), -6.0)
			Captions.say(self, "The stone is finished. The empty niche on the roof walk is for it.", 5.0)
			_show()


## The mallet, held by the end of its handle, `lift` radians short of the chisel's butt. At 0 its side is on the butt.
func _swing(lift: float) -> void:
	var along := Basis.from_euler(AIM) * Vector3.BACK
	var down := Vector3(0.1, -1.0, 0.25)
	var up := -(down - along * down.dot(along)).normalized()
	var grip := along * (0.19 + 0.056) * BIG - up * 0.215 * BIG
	var turned := Basis(up.cross(along).normalized(), lift)
	_mallet.transform = Transform3D(turned * Basis(along, up, along.cross(up)).scaled_local(Vector3.ONE * BIG), grip)


## One blow of the mallet.
func strike() -> void:
	var taken := stone.cut(spot, _along, tool)
	sound("cathedral_roof_chisel_%d" % randi_range(0, 2), _touching(), -9.0 if taken > 0.05 else -15.0, randf_range(0.94, 1.08) * (1.0 if tool == 0 else 0.88))
	_work(taken)


func _work(taken: float) -> void:
	if taken <= 0.0:
		return
	if not _touched:
		_touched = true
		_station.say_hint(CUTTING)
	if tool < 2 and taken > 0.2:
		_chips.position = _touching()
		_chips.restart()


func _place_hand() -> void:
	_hand.position = _touching()
	_hand.rotation = Vector3(LEAN, 0, 0)


func _anew() -> void:
	if not gone and _touched and stone.progress() < DONE and _since >= 0.0:
		_since = -1.0 # Asks once.
		Captions.say(self, "There is an unfinished stone on the banker. Set up a new block again to replace it.", 4.0)
		return
	var last := stone.design
	stone = CathedralRoofRelief.new()
	stone.choose(last)
	gone = false
	_touched = false
	_praised = false
	_since = 0.0
	sound("cathedral_roof_block", Vector3(0, TOP, 0), -4.0)
	_put_up()
	_show()


func _taken(player: Player) -> void:
	if gone:
		if Hands.has(self, "cathedral_stone"):
			var back := Hands.of(player).give()
			stone.unpack(back.data["stone"] as Dictionary)
			back.queue_free()
			gone = false
			_touched = true
			_praised = true
			sound("cathedral_roof_block", Vector3(0, TOP, 0), -6.0)
			_put_up()
			_show()
		else:
			Captions.say(self, "The stone has been taken. There are new blocks beside the banker.", 3.0)
		return
	gone = true
	sound("cathedral_roof_block", Vector3(0, TOP, 0), -9.0, 1.2)
	Hands.of(player).take(carried(stone.pack()))
	_show()


static func carried(state: Dictionary) -> Held:
	var relief := CathedralRoofRelief.new()
	relief.unpack(state)
	var made := Held.new(&"cathedral_stone", "Your stone", Vector3(0.42, 0.42, 0.22))
	made.add_child(relief.body())
	made.data["stone"] = state
	made.mass = 6.0
	made.pose = Transform3D(Basis.from_euler(Vector3(-0.35, 0.25, 0)), Vector3(0.16, -0.62, -0.72))
	return made
