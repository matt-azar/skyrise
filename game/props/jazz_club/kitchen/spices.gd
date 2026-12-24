class_name LullKitchenSpices
extends Prop
## A shelf of tins over the counter. Each can be opened.

const TINS: Array[Array] = [
	["PEPPER", "This is black pepper.", "#1f2a52"], ["CAYENNE", "The cayenne is hot.", "#b83a24"], ["PAPRIKA", "This is sweet paprika.", "#c8552c"], ["SAGE", "The sage is for sausage.", "#5f7d56"],
	["THYME", "This is dried thyme.", "#7c8a5c"], ["NUTMEG", "There is a small grater in with the nutmeg.", "#a8743c"], ["CINNAMON", "This is ground cinnamon.", "#9a4a28"], ["CLOVES", "These are whole cloves.", "#5a3424"],
	["MUSTARD", "This is dry mustard.", "#d0a030"], ["BAY", "These are dried bay leaves.", "#6a7a48"], ["VANILLA", "Two vanilla beans are left.", "#e0cf9c"], ["GINGER", "This is ground ginger.", "#2f5a48"],
]


func _ready() -> void:
	for i: int in TINS.size():
		var at := Vector3(-0.53 + (i % 6) * 0.212, 0.022 + 0.24 * float(i < 6), 0.0)
		var tin := pivot(at)
		part(PenthouseLarder.cached("lull_tin_%s" % TINS[i][2], func() -> Mesh: return PenthouseLarder.gather([
			[PenthouseLarder.slab(Vector3(0.085, 0.125, 0.06), 0.01, "%s r0.35 m0.2" % TINS[i][2]), Vector3(0, 0.0625, 0)], [Blocks.box_mesh(Vector3(0.062, 0.02, 0.045), "#c9a45c r0.35 m0.8"), Vector3(0, 0.132, 0)],
			[Blocks.box_mesh(Vector3(0.072, 0.046, 0.0612), "#f1e6c6 r0.7"), Vector3(0, 0.068, 0)], [Blocks.box_mesh(Vector3(0.072, 0.003, 0.0616), "#c9a45c r0.4 m0.5"), Vector3(0, 0.048, 0)], [Blocks.box_mesh(Vector3(0.072, 0.003, 0.0616), "#c9a45c r0.4 m0.5"), Vector3(0, 0.088, 0)]])), Vector3.ZERO, tin)
		words(TINS[i][0], 0.0145, Vector3(0, 0.068, 0.0312), Color("2a2622"), "deco", tin)
		tin.rotation.y = 0.12 * sin(i * 2.7)
		handle("Open the %s tin" % String(TINS[i][0]).to_lower(), Vector3(0.11, 0.17, 0.09), Vector3(0, 0.075, 0), func(_player: Player) -> void:
			sound("click", at, -20.0, 0.7)
			create_tween().tween_property(tin, "position:y", at.y, 0.25).from(at.y + 0.03)
			Captions.say(self, TINS[i][1]), tin)
	Blocks.light_from_probes(self)
