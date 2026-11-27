extends Area3D

@onready var timer: Timer = $Timer
const EGG_SCENE = preload("uid://bqt3uck14ktrh")
@onready var game: Node3D = $"../.."

func _ready() -> void:
	#Randomize wait times between eggs
	timer.start(randi_range(40, 80))
	print(game)
	print("Test")

func _on_timer_timeout() -> void:
	spawn_egg()
	print("nest spwaning egg")

func spawn_egg():
	var new_egg = EGG_SCENE.instantiate()
	add_child(new_egg)
	new_egg.global_position = self.global_position
	
