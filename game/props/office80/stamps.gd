extends Office80PaperProp
## A carousel of rubber stamps beside a blotter. A sheet lies on the blotter
## while the player holds a stamp, since they only have one hand free.
##
## The origin is where it rests on the desk, between the two.

const ID := "office80_stamp"
const PAD := Vector3(-0.115, 0.009, 0)
const POST := Vector3(0.125, 0, -0.03)
const REACH := 1.9
const STAMPS: Array[Dictionary] = [
	{"text": "APPROVED", "color": "2f6a40", "wood": "#7a4a26 r0.4"},
	{"text": "DENIED", "color": "b0302a", "wood": "#8a2f24 r0.4"},
	{"text": "RECEIVED\nOCT 17 1986", "color": "2a3f86", "wood": "#5a3a22 r0.4"},
	{"text": "FILE", "color": "26241f", "wood": "#3a2c22 r0.4"},
]

var sheet: Dictionary = {}
var out := -1 # The stamp that is not on the carousel.

var _ring: Node3D
var _hung: Array[Node3D] = []
var _paper: Node3D
var _flying: Node3D


func _ready() -> void:
	_ring = pivot(POST)
	_ring.rotation.y = 0.3
	for i: int in STAMPS.size():
		var arm := pivot(Vector3.ZERO, _ring)
		arm.rotation.y = TAU * i / STAMPS.size()
		var hung := pivot(Vector3(0, 0.037, 0.036), arm)
		stamp_shape(i, self, hung)
		var title := String(STAMPS[i].text).get_slice("\n", 0)
		_hung.append(hung)
		live_handle(func() -> String: return ("Take the %s stamp" % title) if out != i else "",
				Vector3(0.045, 0.1, 0.045), Vector3(0, 0.04, 0), _take.bind(i), hung)
	_paper = pivot(PAD)
	_paper.rotation.y = 0.03
	live_handle(_pad_prompt, Vector3(0.24, 0.03, 0.31), PAD + Vector3(0, 0.008, 0), _use_pad)
	live_handle(func() -> String: return "Put the stamp back" if _held_stamp() >= 0 else "",
			Vector3(0.13, 0.17, 0.13), POST + Vector3(0, 0.085, 0), func(player: Player) -> void: _return(player))
	remember()


func capture() -> Dictionary:
	return {"sheet": sheet}


func restore(state: Dictionary) -> void:
	sheet = state.sheet
	_show()


## A turned wooden grip over a rubber foot, standing on its origin.
static func stamp_shape(number: int, maker: Prop, parent: Node3D) -> void:
	var stamp := STAMPS[number]
	maker.rounded(Vector3(0.036, 0.007, 0.02), 0.0025, Vector3(0, 0.0055, 0), "#4a3222 r0.5", parent)
	maker.box(Vector3(0.034, 0.003, 0.018), Vector3(0, 0.0015, 0), "#%s r0.9" % stamp.color, parent)
	maker.lathe([Vector2(0, 0.009), Vector2(0.009, 0.009), Vector2(0.0075, 0.016), Vector2(0.0055, 0.03), Vector2(0.0075, 0.045), Vector2(0.0115, 0.056),
			Vector2(0.012, 0.064), Vector2(0.0085, 0.072), Vector2(0, 0.074)], Vector3.ZERO, stamp.wood, parent)
	var label := maker.words(String(stamp.text).get_slice("\n", 0), 0.0055, Vector3(0, 0.0058, 0.0104), Color("ece6d4"), "sign", parent)
	label.name = "Label"


func _held_stamp() -> int:
	var held := Hands.carried(self) if is_inside_tree() else null
	return int(held.data.get("stamp", -1)) if held != null and held.id == ID else -1


func _pad_prompt() -> String:
	if _held_stamp() >= 0:
		return "Stamp it" if not sheet.is_empty() else "Stamp the blotter"
	if sheet.is_empty():
		return "Lay the sheet on the blotter" if has_sheet() else ""
	return "Swap the sheet" if has_sheet() else "Take the sheet"


func _take(player: Player, number: int) -> void:
	# A sheet in hand goes onto the blotter, ready for the stamp.
	if has_sheet() and sheet.is_empty():
		sheet = take_from(player)
		_show()
	var before := _held_stamp()
	if before >= 0:
		_return(player)
	out = number
	_hung[number].visible = false
	var title := String(STAMPS[number].text).get_slice("\n", 0)
	var held := Held.new(ID, title.capitalize() + " stamp", Vector3(0.036, 0.074, 0.02))
	held.verb = "Stamp"
	held.data["stamp"] = number
	held.pose = Transform3D(Basis.from_euler(Vector3(0.25, 0.3, -0.1)), Vector3(0.13, -0.17, -0.36))
	stamp_shape(number, self, held)
	held.on_use = func(by: Player) -> void: _stamp_from_afar(by, number)
	held.tree_exiting.connect(_look_for_stamp.call_deferred.bind(number))
	Hands.of(player).take(held)
	sound("click", POST + Vector3(0, 0.1, 0), -10.0, 0.9)


## A stamp left somewhere else finds its own way back to the carousel.
func _look_for_stamp(number: int) -> void:
	if not is_inside_tree() or out != number:
		return
	if _held_stamp() != number:
		await pause(90.0)
		if out == number and _held_stamp() != number:
			out = -1
			_hung[number].visible = true


func _return(player: Player) -> void:
	var number := _held_stamp()
	if number < 0:
		return
	out = -1
	Hands.of(player).discard()
	_hung[number].visible = true
	sound("click", POST + Vector3(0, 0.1, 0), -10.0, 0.75)


func _use_pad(player: Player) -> void:
	var number := _held_stamp()
	if number >= 0:
		_stamp(player, number)
		return
	var was := sheet
	sheet = take_from(player)
	if not was.is_empty():
		give_to(player, was)
	else:
		sound("page", PAD, -10.0)
	_show()


func _stamp_from_afar(player: Player, number: int) -> void:
	if is_inside_tree() and player.global_position.distance_to(global_position) < REACH:
		_stamp(player, number)
		return
	sound_at_hand(player)
	Captions.say(player, "You stamp the back of your hand. %s." % String(STAMPS[number].text).replace("\n", " ").capitalize())


func sound_at_hand(player: Player) -> void:
	Sounds.play(player.camera, "office80_stamp", Vector3(0, -0.2, -0.3), -12.0, 1.2)


func _stamp(player: Player, number: int) -> void:
	if _flying != null:
		return
	var held := Hands.of(player).item
	held.visible = false
	_flying = pivot(PAD + Vector3(randf_range(-0.03, 0.05), 0.12, randf_range(-0.02, 0.08)))
	_flying.rotation.y = randf_range(-0.2, 0.2)
	stamp_shape(number, self, _flying)
	var tween := create_tween().set_trans(Tween.TRANS_QUAD)
	tween.tween_property(_flying, "position:y", PAD.y + 0.001, 0.11).set_ease(Tween.EASE_IN)
	tween.tween_callback(func() -> void:
		sound("office80_stamp", PAD, -3.0, randf_range(0.95, 1.05))
		if not sheet.is_empty():
			sheet = await stamped(sheet, number, self)
			_show())
	tween.tween_interval(0.12)
	tween.tween_property(_flying, "position:y", 0.13, 0.16)
	await tween.finished
	_flying.queue_free()
	_flying = null
	if is_instance_valid(held):
		held.visible = true


## The sheet with the stamp's words added at the foot of its last page. Full
## pages are set a little smaller to make room.
static func stamped(from: Dictionary, number: int, holder: Node) -> Dictionary:
	var made := from.duplicate(true)
	var stamp := STAMPS[number]
	var copied := int(made.get("copy", 0)) > 0
	var page: Array = made.pages[-1]
	page.append({"stamp": stamp.text, "points": 58, "color": "101010" if copied and made.has("picture") else stamp.color})
	made["stamped"] = true
	if made.has("strikes") or made.has("picture"):
		return made
	var room := float(DocumentPage.pixels(made).y) - DocumentPage.MARGIN * 1.4
	var scale := 1.0
	for attempt: int in 6:
		var trial := DocumentPage.new(made, (made.pages as Array).size() - 1)
		trial.position.x = -9000.0 # Measured where nobody sees it.
		holder.add_child(trial)
		await holder.get_tree().process_frame
		await holder.get_tree().process_frame
		var used := trial.column.get_combined_minimum_size().y + DocumentPage.MARGIN
		trial.queue_free()
		if used <= room:
			break
		scale *= 0.92
		_shrink(page, String(made.get("style", "plain")))
	return made


static func _shrink(page: Array, style: String) -> void:
	var body: int = DocumentPage.STYLES[style][5]
	for block: Dictionary in page:
		if block.has("gap"):
			block["gap"] = float(block.gap) * 0.7
		elif not block.has("line"):
			var normal := 64 if block.has("stamp") else (50 if block.has("hand") else (roundi(body * 1.7) if block.has("title") else body))
			block["points"] = maxi(10, roundi(float(block.get("points", normal)) * 0.92))


func _show() -> void:
	for old: Node in _paper.get_children():
		_paper.remove_child(old)
		old.queue_free()
	if not sheet.is_empty():
		Office80Sheets.lying(sheet, _paper, Vector3.ZERO, (sheet.pages as Array).size() - 1)
	refresh()
