extends Interactable

@export var dialogue_id: StringName = &"carta_taller"


func interact(actor: Node) -> void:
	if can_interact(actor):
		Dialogos.solicitar(dialogue_id, self)
