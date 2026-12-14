class_name Synth

# Sonidos y música generados por código (no hacen falta archivos de audio).
# Para usar audio real basta con cambiar lo que devuelven sfx() y music().

const RATE := 22050
const MUSIC_RATE := 16000
const SFX_NAMES := ["swing", "hit", "hurt", "die", "levelup", "pickup", "potion",
	"click", "warn", "charge", "victory", "quest"]
const ARP := [0, 1, 2, 1]

const MUSIC := {
	"village": {"root": 261.63, "chords": [[0, 4, 7], [5, 9, 12], [7, 11, 14], [0, 4, 7]],
		"bpm": 96.0, "div": 2, "wave": "tri", "vol": 0.22},
	"forest": {"root": 220.0, "chords": [[0, 3, 7], [8, 12, 15], [5, 8, 12], [7, 10, 14]],
		"bpm": 78.0, "div": 2, "wave": "tri", "vol": 0.22},
	"dungeon": {"root": 146.83, "chords": [[0, 3, 6], [0, 3, 6], [-2, 1, 5], [0, 3, 7]],
		"bpm": 66.0, "div": 2, "wave": "square", "vol": 0.12},
	"boss": {"root": 164.81, "chords": [[0, 3, 7], [0, 3, 7], [-4, 0, 3], [-2, 2, 5]],
		"bpm": 140.0, "div": 4, "wave": "square", "vol": 0.13},
}

static var _music_cache := {}

static func _n(start: float, dur: float, f0: float, f1: float, vol: float, wave: String, decay: float) -> Dictionary:
	return {"s": start, "d": dur, "f0": f0, "f1": f1, "v": vol, "w": wave, "k": decay}

static func _freq(root: float, semitone: int) -> float:
	return root * pow(2.0, semitone / 12.0)

static func _wave_id(w: String) -> int:
	match w:
		"sine": return 0
		"square": return 1
		"tri": return 2
	return 3

# Forma de onda de una nota (sin volumen), con ataque, caída y cierre suaves.
static func _note_wave(d: float, f0: float, f1: float, k: float, wave_id: int, rate: int) -> PackedFloat32Array:
	var count := int(d * rate)
	var out := PackedFloat32Array()
	out.resize(count)
	var phase := 0.0
	var step0 := TAU * f0 / rate
	var step1 := TAU * (f1 - f0) / rate / maxf(count, 1)
	for i in count:
		var t := float(i) / rate
		phase += step0 + step1 * i
		var s := 0.0
		if wave_id == 0:
			s = sin(phase)
		elif wave_id == 1:
			s = 0.6 if fmod(phase, TAU) < PI else -0.6
		elif wave_id == 2:
			s = asin(sin(phase)) * 2.0 / PI
		else:
			s = randf() * 2.0 - 1.0
		var env := minf(t / 0.004, 1.0) * exp(-k * t)
		var left := d - t
		if left < 0.01:
			env *= left / 0.01
		out[i] = s * env
	return out

static func _render(notes: Array, rate: int, total: float) -> PackedFloat32Array:
	var n := int(total * rate)
	var data := PackedFloat32Array()
	data.resize(n)
	var cache := {}   # las notas repetidas (arpegios) se calculan una sola vez
	for note in notes:
		var wave_id := _wave_id(String(note["w"]))
		var f0: float = note["f0"]
		var f1: float = note["f1"]
		var wav: PackedFloat32Array
		if wave_id != 3 and f0 == f1:
			var key := "%d|%.3f|%.3f|%.2f" % [wave_id, f0, float(note["d"]), float(note["k"])]
			if not cache.has(key):
				cache[key] = _note_wave(note["d"], f0, f1, note["k"], wave_id, rate)
			wav = cache[key]
		else:
			wav = _note_wave(note["d"], f0, f1, note["k"], wave_id, rate)
		var start := int(float(note["s"]) * rate)
		var vol: float = note["v"]
		var last := mini(wav.size(), n - start)
		for i in last:
			data[start + i] += wav[i] * vol
	return data

static func _to_stream(samples: PackedFloat32Array, rate: int, loop: bool) -> AudioStreamWAV:
	var bytes := PackedByteArray()
	bytes.resize(samples.size() * 2)
	for i in samples.size():
		bytes.encode_s16(i * 2, int(clampf(samples[i], -1.0, 1.0) * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = bytes
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = samples.size()
	return w

static func sfx(sound: String) -> AudioStreamWAV:
	var notes: Array = []
	match sound:
		"swing":
			notes = [_n(0.0, 0.12, 0, 0, 0.30, "noise", 20.0), _n(0.0, 0.12, 500, 200, 0.12, "sine", 12.0)]
		"hit":
			notes = [_n(0.0, 0.13, 170, 55, 0.5, "sine", 18.0), _n(0.0, 0.06, 0, 0, 0.3, "noise", 40.0)]
		"hurt":
			notes = [_n(0.0, 0.22, 260, 110, 0.35, "square", 9.0)]
		"die":
			notes = [_n(0.0, 0.35, 420, 70, 0.4, "tri", 6.0), _n(0.0, 0.1, 0, 0, 0.25, "noise", 25.0)]
		"levelup":
			var fl := [523.25, 659.25, 783.99, 1046.5]
			for i in fl.size():
				notes.append(_n(i * 0.1, 0.25, fl[i], fl[i], 0.3, "tri", 5.0))
		"pickup":
			notes = [_n(0.0, 0.12, 700, 1100, 0.3, "sine", 8.0)]
		"potion":
			notes = [_n(0.0, 0.15, 380, 760, 0.3, "sine", 6.0), _n(0.12, 0.2, 600, 1000, 0.3, "sine", 6.0)]
		"click":
			notes = [_n(0.0, 0.05, 900, 700, 0.2, "square", 30.0)]
		"warn":
			notes = [_n(0.0, 0.25, 150, 150, 0.3, "square", 4.0), _n(0.3, 0.25, 150, 150, 0.3, "square", 4.0)]
		"charge":
			notes = [_n(0.0, 0.5, 0, 0, 0.25, "noise", 3.0), _n(0.0, 0.5, 90, 200, 0.3, "sine", 2.0)]
		"victory":
			var fv := [523.25, 659.25, 783.99, 1046.5]
			for i in fv.size():
				notes.append(_n(i * 0.15, 0.3, fv[i], fv[i], 0.3, "tri", 4.0))
			for f in [1046.5, 1318.5, 1568.0]:
				notes.append(_n(0.6, 1.0, f, f, 0.18, "tri", 2.0))
		"quest":
			var fq := [392.0, 493.88, 587.33, 783.99]
			for i in fq.size():
				notes.append(_n(i * 0.1, 0.25, fq[i], fq[i], 0.3, "sine", 5.0))
		_:
			notes = [_n(0.0, 0.05, 440, 440, 0.2, "sine", 20.0)]
	var total := 0.0
	for nt in notes:
		total = maxf(total, float(nt["s"]) + float(nt["d"]))
	return _to_stream(_render(notes, RATE, total + 0.03), RATE, false)

static func music_samples(key: String) -> PackedFloat32Array:
	var cfg: Dictionary = MUSIC[key]
	var beat := 60.0 / float(cfg["bpm"])
	var div: int = cfg["div"]
	var step := beat / div
	var root: float = cfg["root"]
	var wave: String = cfg["wave"]
	var vol: float = cfg["vol"]
	var chords: Array = cfg["chords"]
	var steps := 4 * div
	var notes: Array = []
	for ci in chords.size():
		var chord: Array = chords[ci]
		for s in steps:
			var semi := int(chord[ARP[s % 4]]) + 12
			var f := _freq(root, semi)
			notes.append(_n((ci * steps + s) * step, step * 1.6, f, f, vol, wave, 6.0))
		var chord_start := ci * 4 * beat
		var b1 := _freq(root, int(chord[0]) - 12)
		var b2 := _freq(root, int(chord[2]) - 12)
		notes.append(_n(chord_start, beat * 1.8, b1, b1, vol * 1.3, "tri", 1.5))
		notes.append(_n(chord_start + 2 * beat, beat * 1.8, b2, b2, vol * 1.3, "tri", 1.5))
	return _render(notes, MUSIC_RATE, chords.size() * 4 * beat)

# Solo se usa para generar los archivos de música (tools/make_music.gd).
static func music(key: String) -> AudioStreamWAV:
	if _music_cache.has(key):
		return _music_cache[key]
	var stream := _to_stream(music_samples(key), MUSIC_RATE, true)
	_music_cache[key] = stream
	return stream
