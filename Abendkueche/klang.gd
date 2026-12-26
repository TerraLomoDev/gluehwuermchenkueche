extends Node2D
var data={}
var bgm=AudioStreamPlayer.new()
var nature=AudioStreamPlayer.new()
var tracks=["fruehling","sommer","herbst","winter"]
var season=-1
var timer=12.0
var quiet=false
func _ready():
 add_child(bgm)
 add_child(nature)
func start(shared):
 data=shared
 nature.stream=preload("res://grillen.wav")
 nature.stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
 nature.stream.loop_end=int(nature.stream.get_length()*nature.stream.mix_rate)
 nature.volume_db=-65
 nature.play()
func fx(id):
 if quiet: return
 var p=AudioStreamPlayer.new()
 p.stream=load("res://"+id+".wav")
 p.volume_db=-10 if id=="glocke" else -7
 add_child(p)
 p.finished.connect(p.queue_free)
 p.play()
func tick(dt,outside,mute,hero,snoozing):
 quiet=mute
 var s=int((data.day-1)/2)%4
 if s!=season:
  season=s
  bgm.stream=load("res://"+tracks[s]+".wav")
  bgm.volume_db=-60
  bgm.play()
 if not bgm.playing: bgm.play()
 bgm.volume_db=move_toward(bgm.volume_db,-80 if mute or not data.music else -10,dt*100)
 nature.volume_db=move_toward(nature.volume_db,-80 if mute or data.season=="Winter" else (-3 if outside else -19),dt*95)
 timer-=dt
 if timer<0:
  timer=randf_range(24,43)
  fx("schnarchen" if not outside and snoozing else "wind")
