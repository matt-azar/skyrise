extends Prop
## Low library shelves full of books. Each case hands out one title.

const COLORS: Array[String] = ["b23a2c", "2f5f86", "3f6555", "c8923a", "6b4a6f", "8a5a3a", "d8cfb4", "39706b", "a86a7a", "4a4f5a"]
const TITLES: Array[String] = ["The Long Hall", "Birds of the Pond", "How a Bridge Is Built", "Pia and the Goat", "The Snow Day", "Our Friend the Magnet", "Stories from Norway", "A Year on the Farm"]

## The width of the case, and the heights its books stand at.
@export var wide := 1.6
@export var levels: Array = [0.1, 0.45, 0.8]
@export var deep := 0.16


func _ready() -> void:
	var places: Array[Transform3D] = []
	var colors := PackedColorArray()
	var random := RandomNumberGenerator.new()
	random.seed = hash(name)
	for level: Variant in levels:
		var x := -wide / 2.0 + 0.05
		while x < wide / 2.0 - 0.06:
			var thick := random.randf_range(0.016, 0.042)
			var tall := random.randf_range(0.2, 0.28)
			if random.randf() < 0.06: # Somebody has it out.
				x += 0.09
				continue
			var lean := -0.16 if random.randf() < 0.05 else 0.0
			places.append(Transform3D(Basis(Vector3.BACK, lean) * Basis.from_scale(Vector3(thick, tall, 0.17)), Vector3(x + thick / 2.0, float(level), deep - 0.085 - random.randf() * 0.012)))
			colors.append(Color(COLORS[random.randi() % COLORS.size()]).lightened(random.randf_range(0.08, 0.24)))
			x += thick + 0.002 + (0.04 if lean != 0.0 else 0.0)
	var covers := SchoolKit.crowd(self, SchoolKit.shape("furniture/small", "Cover"), places, colors)
	var pages := SchoolKit.crowd(self, SchoolKit.shape("furniture/small", "Pages"), places)
	pages.visibility_range_end = 9.0
	covers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pages.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var top := float(levels[-1])
	handle("Take a book", Vector3(wide - 0.04, top + 0.25, 0.1), Vector3(0, (top + 0.35) / 2.0, deep), func(player: Player) -> void:
		var hands := Hands.of(player)
		if Hands.has(self, "school_book"):
			hands.discard()
			sound("school_fold", Vector3(0, 1, deep), -8.0)
			return
		var title: String = TITLES[posmod(hash(name), TITLES.size())]
		var made := SchoolThings.held("book", "Library book", "\"%s.\"" % title)
		made.pose.basis = Basis.from_euler(Vector3(0.9, -0.2, 0))
		hands.take(made)
		sound("page", Vector3(0, 1, deep), -8.0, 0.8))
