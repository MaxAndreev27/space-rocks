extends Node

@export var rock_scene : PackedScene
@export var enemy_scene: PackedScene

const MAX_ROCKS_PER_LEVEL = 5

var screensize = Vector2.ZERO
var level = 0
var score = 0
var playing = false

func _ready():
	randomize()
	get_viewport().size_changed.connect(_on_viewport_size_changed)
	_on_viewport_size_changed()

func _on_viewport_size_changed():
	screensize = get_viewport().get_visible_rect().size
	$Background.position = screensize / 2
	var background_size = $Background.texture.get_size()
	var scale_factor = maxf(screensize.x / background_size.x, screensize.y / background_size.y)
	$Background.scale = Vector2.ONE * scale_factor

func _input(event):
	if event.is_action_pressed("pause"):
		if not playing:
			return
		get_tree().paused = not get_tree().paused
		if get_tree().paused:
			$HUD/VBoxContainer/Message.text = "Paused"
			$HUD/VBoxContainer/Message.show()
		else:
			$HUD/VBoxContainer/Message.text = ""
			$HUD/VBoxContainer/Message.hide()
	
	
func spawn_rock(size, pos=null, vel=null):
	if pos == null:
		$RockPath/RockSpawn.progress = randi()
		pos = $RockPath/RockSpawn.position
	if vel == null:
		vel = Vector2.RIGHT.rotated(randf_range(0, TAU)) * randf_range(50, 125)
	var r = rock_scene.instantiate()
	r.screensize = screensize
	r.start(pos, vel, size)
	call_deferred("add_child", r)
	r.exploded.connect(self._on_rock_exploded)
	
func _on_rock_exploded(size, radius, pos, vel):
	$ExplosionSound.play()
	score += 10 * size
	$HUD.update_score(score)
	if size <= 1:
		return
	var split_direction = $Player.position.direction_to(pos)
	if split_direction == Vector2.ZERO:
		split_direction = Vector2.RIGHT.rotated(randf_range(0, TAU))
	for offset in [-1, 1]:
		var dir = split_direction.orthogonal() * offset
		var newpos = pos + dir * radius
		var newvel = dir * vel.length() * 1.1
		spawn_rock(size - 1, newpos, newvel)

func new_game():
	playing = false
	$EnemyTimer.stop()
	get_tree().call_group("rocks", "queue_free")
	get_tree().call_group("enemies", "queue_free")
	get_tree().call_group("projectiles", "queue_free")
	level = 0
	score = 0
	$HUD.update_score(score)
	$Player.reset()
	$HUD.show_message("Get Ready!")
	await $HUD/Timer.timeout
	playing = true
	$Music.play()
	
func new_level():
	$LevelupSound.play()
	$EnemyTimer.start(randf_range(5, 10))
	level += 1
	$HUD.show_message("Wave %s" % level)
	for i in min(level, MAX_ROCKS_PER_LEVEL):
		spawn_rock(3)

func _process(delta):
	if !playing or get_tree().paused:
		return
	if get_tree().get_nodes_in_group("rocks").size() == 0:
		new_level()

func game_over():
	playing = false
	$EnemyTimer.stop()
	get_tree().call_group("enemies", "queue_free")
	get_tree().call_group("projectiles", "queue_free")
	$HUD.game_over()
	$Music.stop()


func _on_enemy_timer_timeout():
	if not playing:
		return
	var e = enemy_scene.instantiate()
	add_child(e)
	e.target = $Player
	$EnemyTimer.start(randf_range(20, 40))
	
	
