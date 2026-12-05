extends RefCounted

## AnimatronicInstance - Estado runtime de um animatrônico ativo

class_name AnimatronicInstance

var character_id: String = ""
var data: AnimatronicData = null
var difficulty: int = 0

# Estado atual
var state: int = 0  # AnimatronicManager.AnimatronicState
var current_location: String = ""
var ai_timer: float = 0.0
var next_decision_time: float = 5.0

# RNG próprio para determinismo
var rng: RNGManager = null

# Flags
var jumpscare_triggered: bool = false
var power_out_reaction: String = "move_to_office"

# Stats da noite
var times_moved: int = 0
var times_attacked: int = 0
var times_blocked: int = 0
var total_active_time: float = 0.0

func _init(char_id: String = "", diff: int = 0, dat: AnimatronicData = null):
	character_id = char_id
	difficulty = diff
	data = dat

func is_active() -> bool:
	return state != 0 and state != 5  # INACTIVE=0, DEACTIVATED=5

func is_attacking() -> bool:
	return state in [2, 3, 4]  # AT_DOOR_LEFT, AT_DOOR_RIGHT, AT_DUCT

func get_state_name() -> String:
	var names = {
		0: "INACTIVE",
		1: "IDLE",
		2: "MOVING",
		3: "AT_DOOR_LEFT",
		4: "AT_DOOR_RIGHT",
		5: "AT_DUCT_LEFT",
		6: "AT_DUCT_RIGHT",
		7: "AT_WINDOW",
		8: "JUMPSCARING",
		9: "DEACTIVATED"
	}
	return names.get(state, "UNKNOWN")

func to_dict() -> Dictionary:
	return {
		"character_id": character_id,
		"difficulty": difficulty,
		"state": state,
		"current_location": current_location,
		"ai_timer": ai_timer,
		"next_decision_time": next_decision_time,
		"jumpscare_triggered": jumpscare_triggered,
		"power_out_reaction": power_out_reaction,
		"times_moved": times_moved,
		"times_attacked": times_attacked,
		"times_blocked": times_blocked,
		"total_active_time": total_active_time,
		"rng_seed": rng.get_global_seed() if rng else 0
	}