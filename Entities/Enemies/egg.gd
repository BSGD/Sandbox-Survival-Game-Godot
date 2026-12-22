extends Node3D

@onready var game: Node3D =  $"../../.."
@onready var hatching_timer: Timer = $HatchingTimer
const CHICKEN_SCENE = preload("uid://lb6rl0brdibr")

func _ready() -> void:
	hatching_timer.start(randi_range(15, 30))
	print(game)

func _on_hatching_timer_timeout() -> void:
	spawn_chicken()

#Spawns the chicken, then despawns the egg. Make it play an animation when one is made
func spawn_chicken():
	var new_chicken:CharacterBody3D = CHICKEN_SCENE.instantiate()
	game.add_child(new_chicken) #This can be changed depending on what the parent should be, just did game because that's where the other chickens are
	new_chicken.global_position = self.global_position
	new_chicken.position.y += 1
	self.queue_free()
