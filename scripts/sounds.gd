class_name FieldSounds
extends Node

var voices: Array[AudioStreamPlayer] = []
var clips := {}
var next := 0

func _ready() -> void:
	for i in 5:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		voices.append(voice)
	for key in ["gulp","clear","tap","timeout","boost"]:
		clips[key] = synth(key)

func play(key: String, pitch := 1.0) -> void:
	if not Journal.sound: return
	var voice := voices[next]
	next = (next+1)%voices.size()
	voice.stream = clips[key]
	voice.pitch_scale = pitch
	voice.volume_db = -9
	voice.play()

func synth(key: String) -> AudioStreamWAV:
	var duration := 0.18 if key=="gulp" else (0.07 if key=="tap" else 0.52)
	var rate := 22050
	var frames := int(duration*rate)
	var pcm := PackedByteArray()
	pcm.resize(frames*2)
	var phase := 0.0
	for i in frames:
		var t := float(i)/rate
		var u := t/duration
		var f := 110.0 + 390.0*exp(-u*7.0)
		match key:
			"clear": f = [330.0,415.3,493.9,659.3][mini(3,int(u*4))]
			"boost": f = 310+u*530
			"timeout": f = 310.0 if u<0.45 else 207.65
			"tap": f = 510-250*u
		phase += TAU*f/rate
		var env := minf(1,t*120)*pow(1-u,1.8)
		pcm.encode_s16(i*2,int((sin(phase)+0.18*sin(phase*2))*env*20000))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = rate
	wav.data = pcm
	return wav
