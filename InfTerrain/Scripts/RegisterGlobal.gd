# Adds this node (or parent) to the global "refs" dictionary.
# Add this script to the node, or incorporate into node's existing script.
# Tick 'is child node' to register parent then destroy self.

extends Node

export(String) var global_name: String = ""
export(bool) var is_child_node: bool = false
onready var globals: Node = get_node_or_null("/root/Globals")


func _ready() -> void:
	if globals:
		assert(global_name.length() >= 5, self.name + ": global name must be 5 characters minimum!")

		if is_child_node:
			globals.refs[global_name] = get_parent()
			queue_free()
		else:
			globals.refs[global_name] = self
	


