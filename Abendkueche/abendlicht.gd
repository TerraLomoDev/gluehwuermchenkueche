extends Node2D

var t=0.0
var boiling=false
var weather="Klar"
var pet_timer=0.0
var rain:AudioStreamPlayer
var simmer:AudioStreamPlayer
var last_step=0
var quiet=false
var cooker=Vector2(300,290)

func sound(clip,db,loop=false):
 var a=AudioStreamPlayer.new()
 var wav=clip as AudioStreamWAV
 if loop:
  wav.loop_mode=AudioStreamWAV.LOOP_FORWARD
  wav.loop_end=int(wav.get_length()*wav.mix_rate)
 else:
  a.pitch_scale=randf_range(0.91,1.08)
  a.finished.connect(a.queue_free)
 a.stream=wav
 a.volume_db=db
 add_child(a)
 a.play()
 return a

func start():
 rain=sound(preload("res://regen.wav"),-60,true)
 simmer=sound(preload("res://kessel.wav"),-60,true)

func tick(dt,hero,steps,cooking,mute,outside=false):
 t+=dt
 pet_timer=maxf(0.0,pet_timer-dt)
 boiling=cooking
 quiet=mute
 if rain:
  rain.volume_db=move_toward(rain.volume_db,-80 if quiet or (outside and weather not in ["Regen","Gewitter"]) else (-3 if weather in ["Regen","Gewitter"] else -17),dt*94)
  var level=-3.0 if cooking else -9.0-clampf(hero.distance_to(cooker)/50,0,24)
  simmer.volume_db=move_toward(simmer.volume_db,-80.0 if quiet or outside else level,dt*90)
  if int(steps/3.2)!=last_step:
   last_step=int(steps/3.2)
   if not quiet: sound(preload("res://schritt.wav"),-7)
 queue_redraw()

func square(p,w,h,c):
 draw_rect(Rect2((p-Vector2(w,h)*0.5).round(),Vector2(w,h)),c)

func halo(p,r,alpha):
 for i in 12:
  draw_circle(p,r*(1-i*0.077),Color(1,0.59,0.13,alpha*0.1))

func fire(p,size,seed_value):
 var time=floor(t*13)*0.077
 var wind=sin(time*6+seed_value)
 var h=round((5+sin(time*11+seed_value)*1.4+wind)*size)
 for j in 6:
  var u=j/6.0
  var q=p+Vector2(round(wind*u*u*size*2),-round(h*u))
  square(q,maxf(2,round(size*(3.3-u*3))),size*1.6,Color("ff8521"))
  if j<4: square(q,round(size*(2.1-u*2)),size*1.5,Color("fff09e"))

func vapor(p,h,rate):
 for j in 2:
  for i in 15:
   var u=fmod(t*rate+i/15.0+j*0.33,1.0)
   var q=p+Vector2((j-0.5)*22+sin(7*u+t*2+j)*h*0.13,-h*u)
   var w=round(h*(0.05+u*0.10))
   square(q,w,w,Color(1,0.94,0.77,sin(u*PI)*0.33))

func _draw():
 var flicker=sin(t*12)*0.06+sin(t*5)*0.11+sin(t*18)*0.044
 draw_set_transform(Vector2(312,457),0,Vector2(1,0.45))
 halo(Vector2.ZERO,210+flicker*130,0.27+flicker)
 draw_set_transform(Vector2.ZERO)
 halo(Vector2(301,351),155+flicker*100,0.4+flicker)
 for j in 7: fire(Vector2(270+j*10,363),5 if j in [0,6] else 7,j*2.7)
 for i in 14:
  var u=fmod(t*(0.4+0.07*(i%6))+i*0.247,1.0)
  square(Vector2(300+sin(i*4.8+u*3)*54,355-u*127),3,5,Color(1,0.69,0.19,(1-u)*0.9))
 for p in [Vector2(476,318),Vector2(964,319),Vector2(1400,568),Vector2(1418,892),Vector2(1288,325)]:
  halo(p,64+sin(p.x+t*6)*12,0.26+flicker*0.5)
  fire(p,3,p.x)
 vapor(cooker,177,0.55 if boiling else 0.33)
 for i in 8:
  var u=fmod(t*(1.9 if boiling else 0.68)+i*0.37,1.0)
  var q=cooker+Vector2(sin(i*51)*32,cos(i*3)*4-13*u*u)
  if u<0.86: draw_arc(q,2+u*4,PI,TAU,7,Color("ffe594"),2)
 for i in (0 if weather=="Klar" else 34):
  var u=fmod(t*(1.5+0.23*(i%5))+i*0.331,1)
  var p=Vector2(677+fmod(i*71.37,190)-u*12,202+u*92)
  if weather=="Schnee": square(p,4,4,Color.WHITE)
  else: draw_line(p,p+Vector2(-2,10),Color(0.78,0.85,1.0,0.28*sin(PI*u)),2)
 for i in 14:
  var p=Vector2(742+sin(i*8.34+t*0.46)*580,323+cos(i*5.47+t*0.7)*230+sin(t*2+i)*13)
  var pulse=0.5+0.5*sin(t*2.5+i*4)
  halo(p,18+pulse*10,pulse*0.47)
  square(p,5,5,Color(1,0.91,0.42,pulse))
 for i in 3:
  var p=Vector2(830+sin(t*0.84+i*8)*124+sin(t*3+i)*16,162+sin(t*1.62+i*6.8)*49)
  var flap=absf(sin(t*16+i))*8
  for s in [-1,1]:
   square(p+Vector2(flap*s,-3),flap+1,7,Color("ffda80"))
   square(p+Vector2(flap*s,2),flap*0.8,5,Color("ec984f"))
  square(p,4,10,Color("78412b"))
