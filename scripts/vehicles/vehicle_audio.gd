extends AudioStreamPlayer
## VehicleAudio: sonido sintetizado en tiempo real (el proyecto no tiene audio).
## - Motor: armónicos a la frecuencia de encendido (RPM/60 × 2 en un 4 cilindros),
##   más fuerte y áspero con el acelerador; caída breve en cada cambio.
## - Neumáticos: ruido filtrado proporcional al deslizamiento trasero.
## - Choques: golpe de ruido que decae, según la fuerza del impacto.

const MIX_RATE := 22050.0

var vehicle: RigidBody3D
var _playback: AudioStreamGeneratorPlayback
var _phase := 0.0
var _noise := 0.0
var _skid := 0.0
var _impact := 0.0
var _shift_dip := 0.0
var _engine_freq := 30.0 # Hz actuales (para pruebas)


func setup(v: RigidBody3D) -> void:
	vehicle = v
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = MIX_RATE
	gen.buffer_length = 0.12
	stream = gen
	volume_db = -8.0
	vehicle.transmission.shifted.connect(func(_g, _up): _shift_dip = 1.0)
	vehicle.impact.connect(func(strength): _impact = clampf(strength / 12.0, 0.2, 1.0))


func start_engine() -> void:
	play()
	_playback = get_stream_playback()


func stop_engine() -> void:
	stop()
	_playback = null


func engine_frequency() -> float:
	return _engine_freq


func _process(delta: float) -> void:
	if _playback == null:
		return
	var rpm: float = vehicle.transmission.rpm
	_engine_freq = rpm / 60.0 * 2.0
	var engine_load: float = 0.35 + 0.65 * vehicle.throttle
	_shift_dip = maxf(_shift_dip - delta * 5.0, 0.0)
	var engine_amp: float = (0.16 + 0.18 * vehicle.throttle) * (1.0 - 0.6 * _shift_dip)
	var skid_target: float = clampf((vehicle.physics.slip - 2.5) / 6.0, 0.0, 1.0) * 0.32 if vehicle.physics.grounded else 0.0
	var step := _engine_freq / MIX_RATE
	var frames := _playback.get_frames_available()
	for i in frames:
		_phase = fmod(_phase + step, 1.0)
		var a := _phase * TAU
		var engine := sin(a) + 0.55 * sin(a * 2.0) * engine_load + 0.3 * sin(a * 3.0) * engine_load
		_noise = lerpf(_noise, randf() * 2.0 - 1.0, 0.18)
		_skid = lerpf(_skid, skid_target, 0.0005)
		_impact *= 0.99975
		var s: float = engine * engine_amp + _noise * (_skid + _impact * 0.9)
		_playback.push_frame(Vector2(s, s))
