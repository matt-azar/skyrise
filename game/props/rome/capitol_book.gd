class_name RomeCapitolBook
extends Document
## A thick book lying open on a lectern, whose pages are written while the player is
## here. Its origin in the floor's data is the lectern's.

const TOP := 0.975
const TILT := deg_to_rad(24.0)


func _ready() -> void:
	transform = transform * Transform3D(Basis(Vector3.RIGHT, TILT), Vector3(0, TOP, 0.02))
	super()
	data = data.duplicate(true)
	var shape := size()
	Blocks.add_mesh(self, "Leaves", Blocks.rounded_mesh(Vector3(shape.x + 0.004, 0.026, shape.y + 0.004), 0.008, "#cdbb8d r1"), Vector3(0, -0.0145, 0)).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	Blocks.add_mesh(self, "Cover", Blocks.rounded_mesh(Vector3(shape.x + 0.03, 0.01, shape.y + 0.03), 0.004, "#4a1a16 r0.6"), Vector3(0, -0.03, 0)).gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	var rome := Rome.of(self)
	if rome != null:
		rome.news.connect(_on_news)
		rome.restored.connect(_write)
	_write()


func _on_news(_what: StringName, _about: Dictionary) -> void:
	pass


## Fills data.pages.
func _write() -> void:
	pass
