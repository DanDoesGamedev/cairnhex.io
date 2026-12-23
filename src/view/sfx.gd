# Sounds made in code, so there are no audio files to load. Plays on the Master bus.
class_name Sfx
extends AudioStreamPlayer

const RATE := 22050


func _init() -> void:
	stream = _shatter()
	volume_db = -8.0


# A burst of noise over a few high, quickly fading rings: breaking glass or stone.
static func _shatter() -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var rings: Array[Vector3] = [] # frequency, start, loudness
	for i in 9:
		rings.append(Vector3(rng.randf_range(1800, 6200), rng.randf_range(0.0, 0.09), rng.randf_range(0.08, 0.2)))
	var bytes := PackedByteArray()
	var count := int(RATE * 0.38)
	bytes.resize(count * 2)
	var last := 0.0
	for i in count:
		var t := i / float(RATE)
		var noise := rng.randf_range(-1.0, 1.0)
		var v := (noise - last) * 0.45 * exp(-t * 32.0)
		last = noise
		for r in rings:
			if t >= r.y:
				v += sin(TAU * r.x * t) * r.z * exp(-(t - r.y) * 26.0)
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	return wav
