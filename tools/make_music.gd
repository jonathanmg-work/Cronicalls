extends SceneTree

# Genera los archivos de música de assets/music/ con el sintetizador del juego.
# Ejecutar desde la carpeta del proyecto:
#   godot --headless --path . --script res://tools/make_music.gd
# Para usar tu propia música, sustituye los .wav de assets/music/ con el mismo nombre.

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/music"))
	for key in Synth.MUSIC:
		var t := Time.get_ticks_msec()
		var samples := Synth.music_samples(key)
		var peak := 0.0001
		for v in samples:
			peak = maxf(peak, absf(v))
		var gain := 0.5 / peak   # normalizar el volumen de todas las pistas
		for i in samples.size():
			samples[i] *= gain
		var stream := Synth._to_stream(samples, Synth.MUSIC_RATE, false)
		var path := ProjectSettings.globalize_path("res://assets/music/%s.wav" % key)
		var err := stream.save_to_wav(path)
		print("%-8s %s  (%d ms, %.1f s)" % [key, "OK" if err == OK else "ERROR %d" % err, Time.get_ticks_msec() - t, samples.size() / float(Synth.MUSIC_RATE)])
	quit()
