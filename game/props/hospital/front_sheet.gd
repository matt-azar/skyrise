class_name HospitalFrontSheet
extends Document
## A paper whose words are made while the game runs. Set `written` before adding it,
## or call `rewrite`. `fresh`, if given, is asked for the words each time it is read.

const FILE := "hospital_front_made"

var written: Dictionary = {}
var fresh := Callable()


func _ready() -> void:
	if written.is_empty() and fresh.is_valid():
		written = fresh.call()
	var id := "p%d" % get_instance_id()
	(_files.get_or_add(FILE, {}) as Dictionary)[id] = written
	text = FILE + "/" + id
	super()


func rewrite(words: Dictionary) -> void:
	written = words
	data = words
	page = mini(page, (data.pages as Array).size() - 1)
	if is_node_ready():
		_draw_page()


func use(by: Player) -> void:
	if fresh.is_valid():
		page = 0
		rewrite(fresh.call())
	super(by)


func _exit_tree() -> void:
	super()
	if _files.has(FILE):
		(_files[FILE] as Dictionary).erase(text.get_slice("/", 1))
