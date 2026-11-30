extends Area2D

const Art := preload("res://scripts/art.gd")
## Acid bubble spat by floaters. Can be destroyed with the melee attack.

var velocity := Vector2.ZERO
var game: Node2D
var player: CharacterBody2D
var age := 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 1 | 2
	var shape := CircleShape2D.new()
	shape.radius = 5.0
	var cs := CollisionShape2D.new()
	cs.shape = shape
	add_child(cs)
	body_entered.connect(_on_body)
	add_to_group("enemy_bullets")


func _physics_process(delta: float) -> void:
	age += delta
	position += velocity * delta
	if age > 3.5:
		queue_free()
	queue_redraw()


func _on_body(body: Node) -> void:
	if body == player:
		if player.inv > 0.0:
			return
		player.hurt(1, position.x)
	queue_free()


func _draw() -> void:
	Art.soft(self, Vector2.ZERO, 16.0, Color(Art.ORANGE, 0.6))
	draw_circle(Vector2.ZERO, 6.5, Art.INK)
	draw_circle(Vector2.ZERO, 5.2, Color("ff7a3c"))
	Art.soft(self, Vector2(-1.5, -1.5), 3.5, Color(1, 1, 1, 0.9))
