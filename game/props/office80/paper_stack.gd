extends Prop
## Vesper letterhead, ready to be thrown away.


func _ready() -> void:
	var sheet := {"name": "letterhead", "style": "typed", "size": [0.21, 0.28], "pages": [[{"title": "VESPER MUTUAL", "center": true}, {"small": "ASSURANCE COMPANY.  RECORDS DIVISION", "center": true}, {"line": true}]]}
	var top := QuadMesh.new()
	top.size = Vector2(0.21, 0.28)
	top.material = Office80Sheets.page_material(self, sheet)
	part(top, Vector3(0.001, 0.0555, 0.002)).rotation = Vector3(-PI / 2.0, 0.02, 0)
	handle("Crumple a sheet", Vector3(0.24, 0.08, 0.3), Vector3(0, 0.035, 0), func(player: Player) -> void: Office80PaperBall.crumple(player))
