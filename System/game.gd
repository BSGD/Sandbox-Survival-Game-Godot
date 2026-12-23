extends Node3D

@export var egg_scene: PackedScene
func _ready() -> void:
	get_tree().node_added.connect(_on_node_added)
	for node in get_tree().get_nodes_in_group("PassiveMobs"):
		_try_connect_chicken(node)

func _on_node_added(node: Node) -> void:
	if node.is_in_group("PassiveMobs"):
		_try_connect_chicken(node)

func _try_connect_chicken(chicken: Node) -> void:
	if chicken.has_signal("laid_egg") and not chicken.laid_egg.is_connected(_on_chicken_laid_egg):
		chicken.laid_egg.connect(_on_chicken_laid_egg)
		
func _on_chicken_laid_egg(spawn_pos: Vector3, _nest: Node3D) -> void:
	if egg_scene == null:
		return
	var egg := egg_scene.instantiate() as Node3D
	if egg == null:
		return
	add_child(egg)
	egg.global_position = spawn_pos
