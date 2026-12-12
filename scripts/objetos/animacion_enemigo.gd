extends AnimatedSprite2D
## Usa la tira lateral reflejada al mirar al otro lado. Si falta una tira, conserva idle.

func orientar(direccion: Vector2) -> void:
	var animacion: StringName = &"idle"
	flip_h = false
	if direccion != Vector2.ZERO:
		if absf(direccion.x) > absf(direccion.y):
			animacion = &"right"
			flip_h = direccion.x < 0
		else:
			animacion = &"up" if direccion.y < 0 else &"down"
	if not sprite_frames.has_animation(animacion):
		animacion = &"idle"
	if animation != animacion or not is_playing():
		play(animacion)
