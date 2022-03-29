extends Node


# Declare member variables here. Examples:
# var a = 2
# var b = "text"
onready var globals: Node = get_node_or_null("/root/Globals")


# Called when the node enters the scene tree for the first time.
func _ready():
	call_deferred("check")
	#yield(check(),"completed")
	print("done")


func check():
	if globals:
		var node_to_delete = globals.get_value_or_null("XXXXX")
		if node_to_delete:
			print(node_to_delete)
			node_to_delete.queue_free()
			yield(get_tree().create_timer(1),"timeout")
			var x = globals.get_value_or_null("XXXXX", false)
			if x: print(x)
