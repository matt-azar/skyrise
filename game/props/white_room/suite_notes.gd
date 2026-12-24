class_name WhiteRoomNotes
extends Document
## The pages of the guest's notebook, as many as have been written. "entries" in
## the data has four for each life. After the last life there, its entries repeat.

const PAGE_LIVES := 6 # The earliest are torn out after this many.

var written := 0


func _ready() -> void:
	super()
	data = data.duplicate(true)
	_write()
	var room := WhiteRoom.of(self)
	if room != null:
		room.aged.connect(func(_age: int) -> void: _write())
		room.restored.connect(_write)


func use(by: Player) -> void:
	if player == null:
		_write()
		page = (data.pages as Array).size() - 1 # It falls open at the last entry.
		_draw_page()
	super(by)


func _write() -> void:
	if player != null:
		return
	var room := WhiteRoom.of(self)
	var life := room.lives if room != null else 0
	var age := room.age if room != null else 0
	var lives: Array = data.entries
	var pages: Array = [data.cover]
	written = 0
	for one: int in range(maxi(0, life - PAGE_LIVES), life + 1):
		var entries: Array = lives[mini(one, lives.size() - 1)]
		for at: int in (4 if one < life else age + 1):
			written += 1
			pages.append([{"gap": 6}, {"hand": entries[at], "points": [44, 45, 48, 52][at], "color": ["2b3a66", "33406a", "474f70", "5a5f76"][at], "age": at}])
	data.pages = pages
	page = clampi(page, 0, pages.size() - 1)
	_draw_page()


## The older the hand, the less steady.
func _draw_page() -> void:
	super()
	var blocks: Array = data.pages[page]
	var age: int = (blocks[-1] as Dictionary).get("age", 0)
	if age == 0:
		return
	var sheet := _sheet.get_child(_sheet.get_child_count() - 1) as DocumentPage
	var shaky := ShaderMaterial.new()
	shaky.shader = load("res://game/props/white_room/suite_shaky.gdshader") as Shader
	shaky.set_shader_parameter(&"amount", [0.0, 1.4, 3.6, 5.5][age])
	(sheet.column.get_child(-1) as CanvasItem).material = shaky
