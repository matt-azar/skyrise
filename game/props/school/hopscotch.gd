extends Prop
## Hopscotch chalked on the hall floor. Each square has its note. The origin is
## at the near end, and it runs toward -Z.

const SIZE := Vector2(1.28, 3.2)
const SQUARE := 0.4
const LAST := 7 # Rows, with HOME on top.
const NOTES: Array[float] = [1.0, 1.122, 1.26, 1.335, 1.498, 1.682, 1.888, 2.0]

var _row := -1
var _was := -1


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = SIZE
	var chalk := StandardMaterial3D.new()
	chalk.albedo_texture = load(SchoolKit.FOLDER + "hopscotch.webp") as Texture2D
	chalk.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	chalk.roughness = 0.9
	chalk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	quad.material = chalk
	part(quad, Vector3(0, 0.004, -SIZE.y / 2.0)).rotation.x = -PI / 2.0


func _physics_process(_delta: float) -> void:
	var player := SchoolKit.player(self)
	if player == null:
		return
	var at := to_local(player.global_position)
	var row := floori((-at.z - 0.12) / SQUARE) if absf(at.x) < 0.5 and absf(at.y) < 0.6 else -1
	if row < 0 or row > LAST:
		row = -1
	if row == _was:
		return
	_was = row
	if row < 0:
		_row = -1
	elif row == _row + 1:
		_row = row
		sound("school_hop", at, -11.0, NOTES[row])
		if row == LAST - 1:
			sound("school_done", at, -9.0)
			fact("school_hopscotch")
			Captions.say(self, "Home.")
