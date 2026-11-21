class_name PlaceholderSounds
extends RefCounted

## Ses dosyası gelene kadar kodla üretilen kısa sesler (16 bit, mono,
## 22050 Hz). Gürültü her ses için sabit tohumla: her açılışta aynı ses.

const RATE := 22050


static func make(sound: StringName) -> AudioStreamWAV:
	match sound:
		&"swing":
			return _build(0.13, sound, func(t: float, d: float, noise: float) -> float:
				return noise * sin(PI * t / d) * 0.32)
		&"hit":
			return _build(0.1, sound, func(t: float, _d: float, noise: float) -> float:
				return (noise * 0.45 + sin(TAU * 140.0 * t) * 0.55) * exp(-t * 38.0))
		&"crit":
			return _build(0.18, sound, func(t: float, _d: float, noise: float) -> float:
				var ring := sin(TAU * lerpf(980.0, 520.0, t / 0.18) * t) * 0.35 * exp(-t * 14.0)
				return (noise * 0.4 + sin(TAU * 120.0 * t) * 0.5) * exp(-t * 30.0) + ring)
		&"hurt":
			return _build(0.22, sound, func(t: float, d: float, _noise: float) -> float:
				var tone := signf(sin(TAU * lerpf(230.0, 110.0, t / d) * t))
				return tone * 0.3 * exp(-t * 9.0))
		&"dash":
			return _build(0.17, sound, func(t: float, d: float, noise: float) -> float:
				return noise * sin(PI * t / d) * 0.28 * (1.0 - t / d * 0.5))
		&"jump":
			return _build(0.1, sound, func(t: float, d: float, _noise: float) -> float:
				return sin(TAU * lerpf(320.0, 620.0, t / d) * t) * 0.3 * (1.0 - t / d))
		&"land":
			return _build(0.1, sound, func(t: float, _d: float, noise: float) -> float:
				return (sin(TAU * 85.0 * t) * 0.6 + noise * 0.25) * exp(-t * 40.0))
		&"death":
			return _build(0.36, sound, func(t: float, d: float, noise: float) -> float:
				return (noise * 0.4 + sin(TAU * lerpf(170.0, 55.0, t / d) * t) * 0.45) * exp(-t * 8.0))
		&"click":
			return _build(0.035, sound, func(t: float, _d: float, _noise: float) -> float:
				return sin(TAU * 1250.0 * t) * 0.3 * exp(-t * 90.0))
	# Sonradan eklenen sesler (kalkan, iksir, sandık...): ses adından
	# türeyen perdeyle kısa bir çınlama; dosyası olduğu sürece duyulmaz.
	if AudioManager.SOUNDS.has(sound):
		var pitch := 180.0 + float(absi(hash(String(sound))) % 700)
		return _build(0.16, sound, func(t: float, d: float, noise: float) -> float:
			return (sin(TAU * pitch * t) * 0.35 + noise * 0.15) * (1.0 - t / d))
	return null


## shape(t, süre, gürültü) -> -1..1 örnek. Gürültü hafifçe süzülmüş
## (tek kutuplu alçak geçiren): cızırtı yerine "fış".
static func _build(seconds: float, sound: StringName, shape: Callable) -> AudioStreamWAV:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(String(sound))
	var count := int(seconds * RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var smooth := 0.0
	for i in count:
		var t := float(i) / RATE
		smooth = lerpf(smooth, rng.randf_range(-1.0, 1.0), 0.35)
		var value: float = shape.call(t, seconds, smooth)
		data.encode_s16(i * 2, int(clampf(value, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream
