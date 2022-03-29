# Adds this node to the global "refs" dictionary.
# Add this script to the node, or incorporate into node's existing script.

extends Node

export(String) var global_name: String = ""
onready var globals: Node = get_node_or_null("/root/Globals")


func _ready() -> void:
	if globals:
		assert(global_name.length() >= 5, self.name + ": global name must be 5 characters minimum!")
		globals.refs[global_name] = self


