class_name GenerateChunkParams extends Resource

var chunkIndex: Vector2
var generator: Node
var material: Material
var gridSize: Vector2
var tilesheetSize: Vector2
var tileMargin: Vector2
var offset: Vector3
var marchingSquares: bool
var generatorHasValueFunc: bool
var generatorHasHeightFunc: bool

func _init(
	_chunkIndex: Vector2,
	_generator: Node,
	_material: Material,
	_gridSize: Vector2,
	_tilesheetSize: Vector2,
	_tileMargin: Vector2,
	_offset: Vector3,
	_marchingSquares: bool,
	_generatorHasValueFunc: bool,
	_generatorHasHeightFunc: bool
) -> void:
	chunkIndex = _chunkIndex
	generator = _generator
	material = _material
	gridSize = _gridSize
	tilesheetSize = _tilesheetSize
	tileMargin = _tileMargin
	offset = _offset
	marchingSquares = _marchingSquares
	generatorHasValueFunc = _generatorHasValueFunc
	generatorHasHeightFunc = _generatorHasHeightFunc
