extends Office80PaperProp
## Two letter trays, one over the other. Each holds a stack of sheets: the player
## takes the top one or adds what they carry.
##
## The origin is where it rests on the desk.

const LEVELS: Array[float] = [0.09, 0.0095]
const MOST := 24
const DRAWN := 7

## Papers in the upper and lower tray, bottom sheet first: names from
## data/documents such as "office80_paper/chain_letter".
@export var upper: PackedStringArray = []
@export var lower: PackedStringArray = []
@export var upper_label := "IN"
@export var lower_label := "OUT"

var stacks: Array[Array] = [[], []]

var _piles: Array[Node3D] = []


func _ready() -> void:
	for level: int in 2:
		for id: String in [upper, lower][level]:
			var sheet := Document.find(id)
			if sheet.is_empty():
				push_error("No document called " + id)
			else:
				stacks[level].append(sheet)
		_piles.append(pivot(Vector3(0, LEVELS[level], 0)))
		var tag := box(Vector3(0.05, 0.016, 0.002), Vector3(-0.09, LEVELS[level] + 0.0055, 0.1628), "#ece6d4 r0.8")
		words([upper_label, lower_label][level], 0.0125, Vector3(0, 0, 0.0015), Color("2a2622"), "sign", tag)
		live_handle(_prompt.bind(level), Vector3(0.25, 0.055, 0.33), Vector3(0, LEVELS[level] + 0.022, 0), _use.bind(level))
	remember()
	_show()


func capture() -> Dictionary:
	return {"stacks": stacks.duplicate(true)}


func restore(state: Dictionary) -> void:
	stacks.assign(state.stacks)
	_show()


func _prompt(level: int) -> String:
	if has_sheet():
		return "Put it in the tray"
	return "" if stacks[level].is_empty() else "Take the " + String((stacks[level][-1] as Dictionary).get("name", "sheet"))


func _use(player: Player, level: int) -> void:
	if has_sheet():
		if stacks[level].size() >= MOST:
			Captions.say(self, "The tray is full.")
			return
		stacks[level].append(take_from(player))
		sound("page", Vector3.ZERO, -9.0)
	elif not stacks[level].is_empty():
		give_to(player, stacks[level].pop_back())
	_show()


func _show() -> void:
	for level: int in 2:
		for old: Node in _piles[level].get_children():
			_piles[level].remove_child(old)
			old.queue_free()
		var stack := stacks[level]
		var first := maxi(0, stack.size() - DRAWN)
		for i: int in range(first, stack.size()):
			var holder := pivot(Vector3((hash(i * 7) % 9 - 4) * 0.0012, (i - first) * 0.0014, (hash(i * 5) % 9 - 4) * 0.0015), _piles[level])
			holder.rotation.y = (hash(i * 3) % 13 - 6) * 0.007
			var shape := OfficePaper.size_of(stack[i])
			if shape.x > 0.24: # A wide page lies sideways.
				holder.rotation.y += PI / 2.0
			if i == stack.size() - 1:
				Office80Sheets.lying(stack[i], holder)
			else:
				var paint := "#%s r0.9" % String((stack[i] as Dictionary).get("paper", DocumentPage.STYLES[String((stack[i] as Dictionary).get("style", "plain"))][0]))
				box(Vector3(shape.x, 0.0009, shape.y), Vector3(0, -0.0008, 0), paint, holder)
	refresh()
