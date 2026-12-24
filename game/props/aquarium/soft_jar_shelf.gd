extends Prop
## The little shelf where Prospera's jar waits.

const AT := Vector3(0, 1.13, 0.15)

var _jar: PuzzleJar
var _handle: Interactable
var _lid_back: MeshInstance3D


func _ready() -> void:
	_jar = PuzzleJar.new_dry()
	_jar.position = AT
	add_child(_jar)
	_handle = handle("Pick up the jar", Vector3(0.3, 0.32, 0.26), AT + Vector3(0, 0.12, 0.02), _use)
	_handle.name = "Shelf"
	FloorManager.when_complete(_refresh)


func _process(_delta: float) -> void:
	# Only the words depend on what the player carries.
	var octopus := Prospera.find(self)
	if octopus == null or _handle == null:
		return
	if not octopus.jar_changed.is_connected(_refresh):
		octopus.jar_changed.connect(_refresh)
		_refresh()
	if octopus.jar == "shelf":
		_handle.prompt = "Pick up the jar"
	elif Hands.has(self, "puzzle_jar"):
		_handle.prompt = "Put the jar back"
	elif Hands.has(self, "jar_lid"):
		_handle.prompt = "Put the lid back"
	_handle.enabled = octopus.jar == "shelf" or Hands.has(self, "puzzle_jar") or Hands.has(self, "jar_lid")


func _use(player: Player) -> void:
	var octopus := Prospera.find(self)
	var hands := Hands.of(player)
	if octopus == null:
		return
	if octopus.jar == "shelf":
		hands.take(PuzzleJar.held_jar())
		octopus.jar = "held"
		octopus.jar_changed.emit()
	elif Hands.has(self, "puzzle_jar"):
		hands.discard()
		octopus.jar = "shelf"
		octopus.jar_changed.emit()
	elif Hands.has(self, "jar_lid"):
		hands.discard()
		if _lid_back == null:
			_lid_back = PuzzleJar._lid_mesh(Blocks.material("aq_brass"))
			_lid_back.position = AT + Vector3(0, 0.019, 0)
			add_child(_lid_back)
		_lid_back.show()
		sound("button", AT, -12.0, 1.3)


func _refresh() -> void:
	var octopus := Prospera.find(self)
	_jar.visible = octopus == null or octopus.jar == "shelf"
	if _lid_back != null and _jar.visible:
		_lid_back.hide()
