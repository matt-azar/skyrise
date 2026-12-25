class_name TelephoneParts
## The shared models of telephones: a body ("dial", "keys", "plain" or "office") and its
## handset, both in any color. See tools/assets/telephone_models.py.

## Where the handset lies on a body, and how it is turned there.
const REST := Transform3D(Basis.IDENTITY, Vector3(0, 0.1145, -0.048))
const OFFICE_REST := Transform3D(Basis(Vector3(0.0, 0.186, -0.983), Vector3(0.0, 0.983, 0.186), Vector3(1.0, 0.0, 0.0)), Vector3(-0.055, 0.078, 0.0))


static func body(to: Node3D, style: String, color: String, at := Vector3.ZERO) -> Node3D:
	return TintedModel.add(to, "telephone_" + style, color, Transform3D(Basis.IDENTITY, at))


## The middle of the grip is at `at`, and the cups are below it.
static func handset(to: Node3D, color: String, at := Transform3D.IDENTITY) -> Node3D:
	return TintedModel.add(to, "telephone_handset", color, at)
