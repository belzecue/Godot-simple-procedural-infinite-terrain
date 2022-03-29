# Global blackboard autoload.
extends Node

# refs: Global reference tracking
# Reading values directly from the dictionary is unsafe due
# to potentially invalid references to deleted objects.
# The safe way to get a value is through get_value_or_null, which will
# return null if key not found or reference was deleted.
# You can optionally omit the check by setting second param to false,
# if you know the node will never be deleted.

var refs: Dictionary = {} # key=refname, value=object


# Always use this method to retrieve a value by key name.
# Returns null if key not found or reference was deleted (in which
# case the entry will be removed from the dictionary).
func get_value_or_null(key: String, check_valid: bool = true):
	if not refs.has(key):
		return null
	elif check_valid:
		if is_instance_valid(refs[key]):
			return refs[key] # Reference still valid
		else:
			refs.erase(key) # Reference invalid! Remove from dictionary
			return null
	else: return refs[key]

