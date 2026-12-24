class_name OfficeSheet
extends Held
## A loose sheet of paper to carry: blank, a document, a photocopy or a picture.
## F holds it up to read, then crumples it into a ball.

const SHAPE := Vector2(0.21, 0.28)
const LOW := Vector3(0.17, -0.17, -0.4)
const COPY_PAPER := "f1f0ec"
const COPY_INK := "303032"

## The document on it, as data/documents has it. Empty on a blank sheet.
var page: Dictionary = {}
## Which document, or "" for a picture or a blank.
var text := ""
## How many times removed from the original this is.
var generation := 0

var _drawn: SubViewport
var _paper: StandardMaterial3D


static func blank() -> OfficeSheet:
	return OfficeSheet.new(&"sheet", "OfficeSheet of paper")


static func of_document(id: String, copies := 0) -> OfficeSheet:
	var found := Document.find(id)
	var sheet := OfficeSheet.new(StringName("sheet:" + id), String(found.get("name", "page")).capitalize() if copies == 0 \
			else "Copy of " + String(found.get("name", "page")))
	sheet.text = id
	sheet.generation = copies
	sheet.page = found if copies == 0 else photocopied(found, copies)
	sheet._draw()
	return sheet


static func of_picture(picture: Image, new_title: String) -> OfficeSheet:
	var sheet := OfficeSheet.new(&"sheet:picture", new_title)
	sheet.verb = "Look"
	if picture != null and not picture.is_empty(): # Without a screen, as in tests.
		sheet._show(ImageTexture.create_from_image(picture))
	return sheet


## A document in grays, a little fainter each time it is copied.
static func photocopied(original: Dictionary, times: int) -> Dictionary:
	var copy := original.duplicate(true)
	var ink := Color(COPY_INK).lerp(Color(COPY_PAPER), clampf(0.14 * times, 0.0, 0.7)).to_html(false)
	copy.merge({"paper": COPY_PAPER, "ink": ink, "accent": ink}, true)
	copy.pages = [copy.pages[0]]
	for block: Dictionary in copy.pages[0]:
		if block.has("hand") or block.has("stamp"):
			block["color"] = ink
	return copy


func _init(new_id: StringName = &"sheet", new_title := "OfficeSheet of paper") -> void:
	super(new_id, new_title, Vector3(SHAPE.x, 0.004, SHAPE.y))
	mass = 0.05
	pose = Transform3D(Basis(Vector3.RIGHT, 1.1), LOW)
	verb = "Crumple" if new_id == &"sheet" else "Read"
	on_use = _use
	_paper = StandardMaterial3D.new()
	_paper.albedo_color = Color("f1efe8")
	_paper.roughness = 0.75
	_paper.cull_mode = BaseMaterial3D.CULL_DISABLED
	var plane := PlaneMesh.new()
	plane.size = SHAPE
	plane.material = _paper
	OfficeItems.add(self, plane, OfficeItems.at(0, 0.002, 0))


func _enter_tree() -> void:
	if _drawn != null: # It may have changed hands before it was drawn.
		_drawn.render_target_update_mode = SubViewport.UPDATE_ONCE


func _draw() -> void:
	var shape: Array = page.get("size", [SHAPE.x, SHAPE.y])
	size = Vector3(shape[0], 0.004, shape[1])
	((get_child(0) as MeshInstance3D).mesh as PlaneMesh).size = Vector2(shape[0], shape[1])
	_drawn = SubViewport.new()
	_drawn.size = DocumentPage.pixels(page)
	_drawn.disable_3d = true
	_drawn.render_target_update_mode = SubViewport.UPDATE_ONCE
	_drawn.add_child(DocumentPage.new(page, 0))
	add_child(_drawn)
	_show(_drawn.get_texture())


func _show(picture: Texture2D) -> void:
	_paper.albedo_color = Color.WHITE
	_paper.albedo_texture = picture
	_paper.emission_enabled = true
	_paper.emission_texture = picture
	_paper.emission_energy_multiplier = 0.12
	_paper.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func _use(player: Player) -> void:
	if verb != "Crumple":
		verb = "Crumple"
		var away := maxf(size.z, size.x / 1.6) * 0.58 / tan(deg_to_rad(Settings.field_of_view) / 2.0)
		pose = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 0, -away))
		var tween := create_tween().set_trans(Tween.TRANS_SINE)
		tween.tween_property(self, "rotation", Vector3(PI / 2.0, 0, 0), 0.2)
		Sounds.play(self, "page", Vector3.ZERO, -14.0, 1.1)
		Hands.of(player).describe()
		return
	var hands := Hands.of(player)
	Sounds.play(player.camera, "paper_crumple", Vector3(0, -0.2, -0.4), -6.0, randf_range(0.92, 1.08))
	hands.discard()
	hands.take(PaperBall.new())


## Lowers it again, for when it is put down or handed over.
func lower() -> void:
	if verb == "Crumple" and id != &"sheet":
		verb = "Read"
	pose = Transform3D(Basis(Vector3.RIGHT, 1.1), LOW)
	rotation = Vector3.ZERO
