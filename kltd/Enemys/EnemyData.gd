# EnemyData.gd
# Daten Struktur für einen einzelnen Gegner
class_name EnemyData
extends RefCounted

var id: int
var position: Vector3
var health: float
var max_health: float
var speed: float
var type: String  # "normal", "fast", "tank", "teleporter", etc.
var special_timer: float = 0.0  # Für Ability Cooldowns
var status_effects: Array = []  # Buffs/Debuffs
var armor: float = 0.0
var resistances: Dictionary = {}  # z.B. {"fire": 0.5, "ice": 0.0}

func _init(p_id: int, p_pos: Vector3, p_type: String = "normal"):
	id = p_id
	position = p_pos
	type = p_type
	
	# Type-spezifische Stats
	match type:
		"normal":
			max_health = 100.0
			speed = 2.0
		"fast":
			max_health = 50.0
			speed = 4.0
		"tank":
			max_health = 300.0
			speed = 1.0
			armor = 5.0
		"teleporter":
			max_health = 80.0
			speed = 2.5
			special_timer = 5.0  # Teleport alle 5 Sekunden
	
	health = max_health
