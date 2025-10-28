# TowerData.gd
# Datenstruktur für einen Turm - Component-based für Crafting System
class_name TowerData
extends RefCounted

var id: int
var position: Vector3
var type: String = "basic"

# Base Stats (können durch Components modifiziert werden)
var damage: float = 10.0
var attack_speed: float = 1.0  # Angriffe pro Sekunde
var range: float = 5.0
var projectile_speed: float = 10.0

# Für Timing
var attack_timer: float = 0.0

# Component System für späteres Crafting
var components: Array = []  # z.B. ["fire_element", "multishot", "chain"]
var modifiers: Dictionary = {}  # Runtime modifications

# Event Hooks für Components
var on_shoot_hooks: Array[Callable] = []
var on_hit_hooks: Array[Callable] = []
var on_kill_hooks: Array[Callable] = []

# Current Target
var current_target: EnemyData = null

func _init(p_id: int, p_pos: Vector3, p_type: String = "basic"):
	id = p_id
	position = p_pos
	type = p_type
	
	# Type-spezifische Base Stats
	match type:
		"basic":
			damage = 10.0
			attack_speed = 1.0
			range = 5.0
		"sniper":
			damage = 50.0
			attack_speed = 0.5
			range = 10.0
		"rapid":
			damage = 5.0
			attack_speed = 3.0
			range = 4.0

# Für späteres Crafting System
func add_component(component_name: String):
	if component_name not in components:
		components.append(component_name)
		_apply_component(component_name)

func _apply_component(component_name: String):
	# Später: Hier kommen die Item-basierten Modifikationen
	match component_name:
		"fire_element":
			modifiers["burn_damage"] = 5.0
		"multishot":
			modifiers["projectile_count"] = 3
		"slow":
			modifiers["slow_effect"] = 0.5
