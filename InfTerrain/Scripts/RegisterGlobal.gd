# Adds parent node to global reference dictionary and destroys self.
# Or just snip code and add to target node's script.

class_name RegisterGlobal, "res://register_global.png" extends Node

# Copy 2 lines below if script node is self, not child.
export(String) var global_name: String = ""
onready var globals: Node = get_node_or_null("/root/Globals")


func _ready() -> void:
	assert(globals, "Must autoload Globals.gd!")
	assert(global_name.length() >= 5, self.name + ": global name must be 5 characters minimum!")
# Normal use, as child node:
	globals.refs[global_name] = get_parent()
	queue_free()
# Remove 2 lines above and only use line below, if script node is self, not child.
	# globals.refs[global_name] = self



