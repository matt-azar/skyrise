class_name HotelPlayingCard
extends Node3D
## A playing card lying flat, that can slide and turn over by itself.
##
## Codes count from 0: suit * 13 + rank - 1, with the suits clubs, diamonds,
## hearts and spades. The origin is its middle and its top points to -Z.

const SIZE := Vector2(0.074, 0.103)
const THICK := 0.0007
const NAMES: Array[String] = ["ace", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "jack", "queen", "king"]
const SUITS: Array[String] = ["clubs", "diamonds", "hearts", "spades"]

static var _meshes: Dictionary[int, ArrayMesh] = {}
static var _paper: StandardMaterial3D

var code := 0
var face_up := false

var _tween: Tween


static func make(new_code: int, up := false) -> HotelPlayingCard:
	var card := HotelPlayingCard.new()
	card.code = new_code
	card.face_up = up
	var mesh := MeshInstance3D.new()
	mesh.mesh = _mesh(new_code)
	mesh.gi_mode = GeometryInstance3D.GI_MODE_DYNAMIC
	card.add_child(mesh)
	card.rotation.z = 0.0 if up else PI
	return card


static func rank_of(card_code: int) -> int:
	return card_code % 13 + 1


static func title(card_code: int) -> String:
	return "%s of %s" % [NAMES[card_code % 13], SUITS[card_code / 13]]


static func shuffled(packs := 1) -> Array[int]:
	var codes: Array[int] = []
	for i: int in 52 * packs:
		codes.append(i % 52)
	codes.shuffle()
	return codes


## Moves in its parent's space with a small lift, and shows `up`.
func slide(to: Vector3, up: bool, wait := 0.0, turn := 0.0, quiet := false) -> void:
	var from := position
	var tilt := rotation.z
	var spin := rotation.y
	var turning := up != face_up
	face_up = up
	if _tween != null:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_interval(maxf(wait, 0.001))
	_tween.tween_callback(func() -> void:
		if not quiet:
			Sounds.play(self, "hotel_card_flip" if turning and from.distance_to(to) < 0.05 else "hotel_card", Vector3.ZERO, -16.0, randf_range(0.9, 1.1)))
	var lift := 0.055 if turning else 0.012
	_tween.tween_method(func(part: float) -> void:
		position = from.lerp(to, part) + Vector3.UP * sin(part * PI) * lift
		rotation = Vector3(0, lerpf(spin, turn, part), lerpf(tilt, 0.0 if up else PI, smoothstep(0.25, 0.9, part))), 0.0, 1.0, 0.38).set_trans(Tween.TRANS_SINE)


static func _mesh(for_code: int) -> ArrayMesh:
	if _meshes.has(for_code):
		return _meshes[for_code]
	if _paper == null:
		_paper = StandardMaterial3D.new()
		_paper.albedo_texture = load("res://art/textures/hotel_cards/cards.jpg") as Texture2D
		_paper.roughness = 0.45
		_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_material(_paper)
	_side(tool, Vector2i(for_code % 13, for_code / 13), 1.0)
	_side(tool, Vector2i(0, 4), -1.0)
	_meshes[for_code] = tool.commit()
	return _meshes[for_code]


static func _side(tool: SurfaceTool, cell: Vector2i, up: float) -> void:
	var corners: Array[Vector2] = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
	for corner: Vector2 in corners:
		tool.set_normal(Vector3(0, up, 0))
		tool.set_uv((Vector2(cell) + Vector2(1.5 / 160.0, 1.5 / 222.0) + corner * Vector2(157.0 / 160.0, 219.0 / 222.0)) / Vector2(13, 5))
		tool.add_vertex(Vector3((corner.x - 0.5) * SIZE.x * up, up * THICK / 2.0, (corner.y - 0.5) * SIZE.y))
