class_name VaultDynamo
## The shelter's own current: from the hand crank or the generator. Its lamps are
## in the group "vault_dynamo_lamps", and its sources in "vault_dynamos".


## From 0 to 1.
static func level(from: Node) -> float:
	var most := 0.0
	for node: Node in from.get_tree().get_nodes_in_group(&"vault_dynamos"):
		most = maxf(most, float(node.call(&"current")))
	return most


static func tell(from: Node) -> void:
	from.get_tree().call_group(&"vault_dynamo_lamps", &"show_level", level(from))
