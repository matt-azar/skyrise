class_name CathedralTreasuryPicture
extends Prop
## A painting, embroidery or leaf of a book in its frame. The player can step up to it and look
## over it closely. The frame is the prop's own boxes, and the picture's middle is its origin.

const FOLDER := "res://art/pictures/cathedral_treasury/"

@export var picture := "resurrection"
@export var width := 1.0
@export var height := 0.8
@export var prompt := "Look at the picture"
## How far the sheet stands off the wall.
@export var off := 0.022
## How far out the part to aim at is, for a picture behind an altar.
@export var reach := 0.04

var _station: PropStation
var _far := 1.0
var _near := 0.3
var _at := Vector3.ZERO # Where the eyes are, from the picture's middle


func _ready() -> void:
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = load(FOLDER + picture + ".jpg") as Texture2D
	paint.roughness = 0.75
	paint.metallic_specular = 0.25
	paint.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var sheet := QuadMesh.new()
	sheet.size = Vector2(width, height)
	sheet.material = paint
	part(sheet, Vector3(0, 0, off))
	_far = maxf(height * 1.25, width * 0.8)
	_near = maxf(_far * 0.35, 0.16)
	_station = station(prompt, "[W] [A] [S] [D]  Look over it      [Space]  Closer", Vector3(width, height, 0.1), Vector3(0, 0, reach), Vector3(0, 0, _far), Vector3.ZERO)
	_station.field_of_view = 50.0
	_station.began.connect(func() -> void:
		_at = Vector3(0, 0, _far)
		set_process(true))
	_station.finished.connect(set_process.bind(false))
	set_process(false)


func _process(delta: float) -> void:
	var stick := _station.stick()
	_at.z = lerpf(_at.z, _near if _station.is_held() else _far, minf(delta * 4.0, 1.0))
	_at.x = clampf(_at.x + stick.x * delta * _at.z * 0.8, -width / 2.0, width / 2.0)
	_at.y = clampf(_at.y - stick.y * delta * _at.z * 0.8, -height / 2.0, height / 2.0)
	_station.aim(global_transform * Transform3D(Basis.IDENTITY, _at))
