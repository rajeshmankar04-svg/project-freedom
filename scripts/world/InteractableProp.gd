extends StaticBody3D
## Reusable interactable prop for Project Freedom (signboards, shops, stalls, etc.).

@export var prompt_text: String = "Inspect"
@export var response_message: String = "Amravati prototype location."


func _ready() -> void:
	add_to_group("interactable")


func get_interact_prompt() -> String:
	return prompt_text


func interact(_player: Node) -> String:
	if GameState != null:
		if prompt_text.find("₹50") >= 0:
			if GameState.spend_money(50):
				for v in get_tree().get_nodes_in_group("vehicle"):
					if v.has_method("repair_full"):
						v.repair_full()
				return "Bharat Fuel: All vehicles repaired & refueled! (-₹50)"
			return "Need ₹50 for repair/fuel! Complete a mission or discover a landmark."
		if prompt_text.find("₹10") >= 0:
			if GameState.spend_money(10):
				if AudioManager != null:
					AudioManager.play_chime()
				return "Vidarbha Chai: Hot masala chai enjoyed! (-₹10)"
	return response_message
