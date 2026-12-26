extends Node2D

const DISHES = [
 ["Waldsüppchen", [0,2], "Wie früher nach dem Pilzesammeln!"],
 ["Sonnencreme", [1,3], "So schmeckt der letzte Sommertag."],
 ["Kürbistopf", [3,0,2], "Das wärmt bis in die Zehen!"],
 ["Gartensuppe", [1,2], "Der Basilikum duftet bis zur Tür!"],
 ["Herbstgulasch", [0,1,3], "Ein ganzer Herbst in einer Schale."],
 ["Mondbrühe", [3,2], "Davon träume ich heute Nacht."]
]
const NAMES = ["Steinpilz","Tomate","Basilikum","Kürbis"]
const INK = Color("39192a")
const PAPER = Color("ffe6ad")
const GOLD = Color("ffbf53")
const FILE = "user://abend.cfg"
var bg = preload("res://gaststube.png")
var icons = [preload("res://pilz.png"),preload("res://tomate.png"),preload("res://kraut.png"),preload("res://kuerbis.png"),preload("res://suppe.png")]
var font = SystemFont.new()
var title = SystemFont.new()
var t = 0.0
var count = 0
var coins = 0
var lights = 0
var pet = false
var muted = false
var selected = []

var heat = 0.0
var stirs = 0
var perfect = 0
var note = ""
var duration = 0.0
var sparks = []


var testing = "--test" in OS.get_cmdline_user_args()

func chime(hz):
 if muted or testing: return
 var sound = AudioStreamWAV.new()
 sound.mix_rate = 22050
 sound.format = AudioStreamWAV.FORMAT_16_BITS
 var data = PackedByteArray()
 data.resize(11024)
 for i in 5512:
  var s = i/22050.0
  data.encode_s16(i*2,int(4900*minf(1,s*140)*exp(-17*s)*(sin(TAU*s*hz)+0.23*sin(TAU*s*hz*2.02))))
 sound.data = data
 var player = AudioStreamPlayer.new()
 player.stream = sound
 add_child(player)
 player.finished.connect(player.queue_free)
 player.play()

func burst(p):
 for i in 17:
  sparks.append([p,Vector2(randf_range(-120,120),randf_range(-210,-45)),randf_range(0.5,1.1)])

func tell(msg):
 note = msg
 duration = 2.4

func box(x,y,w,h,c=INK,edge=GOLD):
 var b=StyleBoxFlat.new()
 b.bg_color=c
 b.set_corner_radius_all(13)
 b.set_border_width_all(4)
 b.border_color=edge
 b.shadow_size=4
 b.shadow_offset=Vector2(0,5)
 b.shadow_color=Color("230e24a0")
 draw_style_box(b,Rect2(x,y,w,h))

func label(txt,x,y,size=26,c=PAPER,f=font):
 draw_string(f,Vector2(x-f.get_string_size(txt,0,-1,size).x/2,y),txt,0,-1,size,c)

func icon(i,p,size):
 draw_texture_rect(icons[i],Rect2(p-Vector2.ONE*size/2,Vector2.ONE*size),false)

func glitter(p,size):
 draw_rect(Rect2(p-Vector2(size,size*3),Vector2(size*2,size*6)),GOLD)
 draw_rect(Rect2(p-Vector2(size*3,size),Vector2(size*6,size*2)),GOLD)
 draw_rect(Rect2(p-Vector2.ONE*size,Vector2.ONE*size*2),Color.WHITE)

func coin(p):
 draw_circle(p,17,Color("9e4523"))
 draw_circle(p,14,GOLD)
 draw_circle(p,10,Color("ee8728"))
 draw_rect(Rect2(p.x-3,p.y-8,6,16),PAPER)

func glow(p,r):
 for j in 10:
  draw_circle(p,r*(1.0-j*0.09),Color(1,0.65,0.09,0.033))


enum {ENTER, WAIT, TALK, FETCH, PICK, READY, COOK, CARRY, EAT, LEAVE, NIGHT}
const NICKS=["Otto","Ida","Finn"]
const PEOPLE=["otto","ida","finn"]
const GREET=["Der See war heute rau. Hast du etwas Warmes?","Die Enkel schlafen endlich. Jetzt bin ich dran!","Die Waldwege sind schon voller bunter Blätter."]
const DOOR=Vector2(768,1170)
const STOVE=Vector2(300,466)
const PANTRY=Vector2(1150,466)
const DOG=Vector2(1270,882)
const LAMPS=[Vector2(490,135),Vector2(736,92),Vector2(978,129),Vector2(820,129)]
const OBSTACLES=[Rect2(0,554,340,175),Rect2(1197,554,400,175),Rect2(0,810,408,250),Rect2(1154,845,400,200),Rect2(516,869,150,160),Rect2(870,869,145,160)]
var pos=Vector2(624,666)
var face="south"
var walking=false
var step=0.0
var guest=DOOR
var direction="north"
var phase=ENTER
var elapsed=0.0
var person=0
var recipe=0
var side=1
var chair=Vector2.ZERO
var sprites={}
var preview="--preview" in OS.get_cmdline_user_args()
var ambience=preload("res://abendlicht.gd").new()

func _ready():
 var room=Sprite2D.new()
 room.centered=false
 room.texture=bg
 room.z_index=-2
 add_child(room)
 ambience.z_index=-1
 add_child(ambience)
 if not testing and not preview: ambience.start()
 font.font_names=["Trebuchet MS","Verdana"]
 title.font_names=["Georgia","Cambria"]
 font.font_weight=700
 title.font_weight=700
 for who in PEOPLE+["leni"]:
  for d in ["north","east","south","west"]:
   sprites[who+d]=load("res://%s/Idle/rotations/%s.png"%[who,d])
 for d in ["north","east","south"]:
  for i in 6:
   sprites[d+str(i)]=load("res://leni/Idle/animations/walking/%s/frame_%03d.png"%[d,i])
 var cfg=ConfigFile.new()
 if not testing and not preview and cfg.load(FILE)==OK:
  for key in ["count","coins","lights","pet","muted"]:
   set(key,cfg.get_value("game",key,get(key)))
  if cfg.get_value("game","stage",0)==4: phase=NIGHT
 welcome()
 if testing: run_test()
 if preview:
  guest=chair
  phase=WAIT
  direction="west"
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png("res://../Abendlicht.png")
  get_tree().quit()

func save_game():
 if testing or preview: return
 var cfg=ConfigFile.new()
 for key in ["count","coins","lights","pet","muted"]:
  cfg.set_value("game",key,get(key))
 cfg.set_value("game","stage",4 if phase==NIGHT else 0)
 cfg.save(FILE)

func welcome():
 person=count%3
 recipe=count%6
 side=1 if count%2==0 else -1
 chair=Vector2(768+side*501,675)
 guest=DOOR
 selected.clear()
 if phase!=NIGHT: phase=ENTER
 direction="north"

func target():
 if phase in [FETCH,PICK]: return PANTRY
 if phase in [READY,COOK]: return STOVE
 return chair

func near():
 return pos.distance_to(target()) < (184 if target()==chair else 163)

func move_player(v,delta):
 var old=pos
 if v.length()>0:
  face=("east" if v.x>0 else "west") if abs(v.x)>abs(v.y) else ("south" if v.y>0 else "north")
  for axis in 2:
   var p=pos
   p[axis]+=v[axis]*delta*340
   p=p.clamp(Vector2(133,468),Vector2(1400,926))
   var valid=true
   for r in OBSTACLES:
    if r.has_point(p): valid=false
   if valid: pos=p
 walking=old!=pos
 if walking: step+=old.distance_to(pos)/29.0

func _process(delta):
 t+=delta
 duration-=delta
 elapsed+=delta
 if phase==COOK: heat+=delta*2.35
 if phase in [ENTER,LEAVE]:
  var goal=chair if phase==ENTER else DOOR
  var dest=goal
  if phase==ENTER and guest.y>chair.y: dest=Vector2(768,chair.y)
  if phase==LEAVE and guest.x!=768: dest=Vector2(768,chair.y)
  if dest.x!=guest.x: direction="east" if dest.x>guest.x else "west"
  else: direction="north" if phase==ENTER else "south"
  guest=guest.move_toward(dest,delta*275)
  if guest==goal:
   if phase==ENTER:
    phase=WAIT
    direction="west" if side==1 else "east"
    chime(650)
   elif count%3==0:
    phase=NIGHT
    save_game()
   else: welcome()
 elif phase==EAT and elapsed>3.1:
  phase=LEAVE
 if phase not in [TALK,PICK,COOK,NIGHT]:
  var v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
  v+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
  move_player(v.normalized(),minf(delta,0.06))
 else: walking=false
 ambience.tick(delta,pos,step,phase==COOK,muted)
 for s in sparks.duplicate():
  s[0]+=s[1]*delta
  s[1].y+=delta*290
  s[2]-=delta
  if s[2]<=0: sparks.erase(s)
 queue_redraw()

func _input(e):
 if e is InputEventMouseButton and e.pressed and e.button_index==1:
  var p=get_local_mouse_position()
  if phase==PICK:
   for i in 4:
    if Rect2(456+i*160,559,144,157).has_point(p): take(i)
  else: use_station()
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_E,KEY_SPACE,KEY_ENTER: use_station()
   KEY_1,KEY_2,KEY_3,KEY_4: take(e.keycode-KEY_1)
   KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
   KEY_ESCAPE:
    if phase==PICK: phase=FETCH
    elif phase==COOK: phase=READY
   KEY_M:
    muted=not muted
    tell("Ton aus" if muted else "Ton an")
    save_game()
   KEY_L:
    if coins>=5 and lights<4:
     coins-=5
     burst(LAMPS[lights])
     lights+=1
     chime(880)
     save_game()
    elif lights<4: tell("Du brauchst 5 Münzen.")
    else: tell("Alle Laternen leuchten!")

func take(i):
 if phase!=PICK: return
 duration=0
 if i not in DISHES[recipe][1]:
  tell("Das steht nicht im Rezept.")
  chime(180)
 elif i not in selected:
  selected.append(i)
  chime(480+selected.size()*90)
  if selected.size()==DISHES[recipe][1].size():
   phase=READY
   burst(PANTRY)

func use_station():
 duration=0
 if phase==NIGHT:
  pet=false
  pos=Vector2(624,666)
  phase=ENTER
  welcome()
  save_game()
 elif phase==TALK:
  phase=FETCH
 elif phase==COOK:
  if absf(sin(heat))<0.37:
   perfect+=1
   burst(STOVE-Vector2(0,145))
  stirs+=1
  heat=-1.57
  chime(410+stirs*95)
  if stirs==3:
   phase=CARRY
   burst(pos)
 elif pos.distance_to(DOG)<159:
  if not pet:
   coins+=1
   pet=true
   save_game()
   tell("Milo findet eine Münze!  +1")
  else: tell("Milo wedelt im Schlaf.")
  burst(DOG)
  ambience.pet_timer=2.6
  chime(820)
 elif near():
  match phase:
   WAIT:
    phase=TALK
    chime(530)
   FETCH: phase=PICK
   READY:
    phase=COOK
    heat=-1.57
    stirs=0
    perfect=0
   CARRY:
    phase=EAT
    if not muted and not testing: ambience.sound(preload("res://teller.wav"),-5)
    direction="east" if side==1 else "west"
    elapsed=0
    coins+=3+perfect
    count+=1
    burst(chair)
    chime(910)
    save_game()


func actor(who,p,d):
 var is_player=who=="leni"
 var moving=walking if is_player else phase in [ENTER,LEAVE]
 var img=sprites[who+d]
 var flip=false
 var bob=round(sin(t*3)*1.5)
 if is_player and moving:
  flip=d=="west"
  img=sprites[("east" if flip else d)+str(int(step)%6)]
  bob=0
 elif moving: bob=-absf(sin(t*12))*8
 elif phase==EAT: bob=sin(t*8)*3
 draw_set_transform(p,0,Vector2(1,0.27))
 draw_circle(Vector2.ZERO,44,Color("39132977"))
 draw_set_transform(p.round(),sin(t*12)*0.045 if moving and not is_player else 0.0,Vector2(-3 if flip else 3,3))
 draw_texture(img,Vector2(-34,-58+bob/3))
 draw_set_transform(Vector2.ZERO)
 if is_player and phase==CARRY:
  icon(4,p+Vector2(-40 if face=="west" else 40,-57),80)
  bowl_steam(p+Vector2(-40 if face=="west" else 40,-72))
 if is_player and phase==READY:
  for i in selected.size(): icon(selected[i],p+Vector2((i-(selected.size()-1)*0.5)*43,-174),46)

func bowl_steam(p):
 for i in 12:
  var u=fmod(t*0.68+i/12.0,1.0)
  var q=p+Vector2(sin(t*3+u*6)*9,-u*66)
  draw_rect(Rect2(q.round(),Vector2(7,8)),Color(1,0.94,0.77,sin(u*PI)*0.52))

func hint():
 if pos.distance_to(DOG)<159: return "E    Milo streicheln"
 match phase:
  ENTER: return NICKS[person]+" kommt herein"
  WAIT: return "E    Bestellung aufnehmen" if near() else "Geh zu "+NICKS[person]+" am Tisch"
  FETCH: return "E    Zutaten wählen" if near() else "Zum Vorrat oben rechts"
  READY: return "E    Kochen" if near() else "Zum Kessel oben links"
  CARRY: return "E    Servieren" if near() else "Bring die Suppe zu "+NICKS[person]
  EAT: return "+%d Münzen   ·   Guten Appetit!"%(3+perfect)
  LEAVE: return "Bis bald, "+NICKS[person]+"!"
 return ""

func _draw():
 for i in lights:
  glow(LAMPS[i],92)
  draw_circle(LAMPS[i],19,Color("ffb428a8"))
  glitter(LAMPS[i],4)
 for p in [Vector2(303,353),Vector2(820,129),Vector2(850,352),Vector2(1400,600),Vector2(596,884)]:
  glow(p,84+sin(t*4+p.x)*9)
 if guest.y>pos.y: actor("leni",pos,face)
 actor(PEOPLE[person],guest,direction)
 if guest.y<=pos.y: actor("leni",pos,face)
 if phase==EAT:
  icon(4,chair+Vector2(side*74,-66),76)
  bowl_steam(chair+Vector2(side*74,-80))
  var sip=pow(0.5-0.5*cos(elapsed*TAU/1.53),1.6)
  var spoon=chair+Vector2(side*lerpf(71,24,sip),-80-41*sip)
  var wrist=chair+Vector2(side*30,-79-19*sip)
  draw_line(wrist,spoon,INK,9)
  draw_line(wrist,spoon,Color("eed9bb"),5)
  draw_circle(wrist,9,Color("ffbf84"))
  draw_circle(spoon,8,Color("fff0d0"))
  draw_circle(spoon,5,GOLD)
  box(432,214,670,77,PAPER,INK)
  label(DISHES[recipe][2],767,263,29,INK,title)
 if phase in [WAIT,FETCH,READY,CARRY]:
  var mark=target()-Vector2(0,202 if target()==chair else 254)
  mark.y+=sin(t*4)*6
  draw_circle(mark,31,INK)
  draw_circle(mark,26,GOLD)
  label("E" if near() else "!",mark.x,mark.y+12,33,INK,title)
 for s in sparks: glitter(s[0],s[2]*3)
 box(30,27,370,75)
 label("Abend %d"%((count-int(phase in [EAT,LEAVE,NIGHT]))/3+1),119,76,29,PAPER,title)
 coin(Vector2(225,64))
 label(str(coins),267,76,29)
 label("%d/3"%(3 if phase==NIGHT else (count-1)%3+1 if phase in [EAT,LEAVE] else count%3),346,74,25,GOLD)
 if phase in [FETCH,READY,CARRY,COOK,PICK]:
  box(1145,27,360,149,PAPER,INK)
  label(NICKS[person]+"  ·  "+DISHES[recipe][0],1325,74,26,INK,title)
  var items=DISHES[recipe][1]
  for i in items.size():
   var p=Vector2(1325+(i-(items.size()-1)*0.5)*85,124)
   draw_circle(p,36,Color("b1c373") if items[i] in selected else Color("efbd83"))
   icon(items[i],p,66)
 else:
  box(1184,27,321,69)
  label("L   Laternen   %d/4   ·   5"%lights,1329,71,22)
  coin(Vector2(1470,62))
 if phase in [TALK,PICK,NIGHT]:
  draw_rect(Rect2(0,0,1536,1024),Color("1b0e2448"))
  box(332,381,872,374,PAPER,INK)
  if phase==TALK:
   label(NICKS[person],768,456,43,INK,title)
   label(GREET[person],768,523,29,INK)
   label("Einmal "+DISHES[recipe][0]+" bitte!",768,589,36,Color("913922"),title)
   box(548,641,440,74)
   label("E    Bestellung annehmen",768,689,27)
  elif phase==PICK:
   label(DISHES[recipe][0],768,455,40,INK,title)
   label("Zutaten mit 1–4 oder per Klick wählen",768,510,27,INK)
   for i in 4:
    var x=528+i*160
    box(x-72,559,144,157,Color("557941") if i in selected else INK)
    icon(i,Vector2(x,618),98)
    label(str(i+1)+"  "+NAMES[i],x,690,21)
  else:
   label("Feierabend",768,476,56,INK,title)
   label("Drei glückliche Gäste und ein leerer Kessel.",768,547,30,INK)
   label("%d Münzen   ·   %d von 4 Laternen"%[coins,lights],768,602,26,Color("963f26"))
   box(548,641,440,74)
   label("E    Nächster Abend",768,689,30)
 elif phase==COOK:
  box(430,545,676,200)
  label("Rühren    %d / 3"%stirs,768,600,35,PAPER,title)
  draw_rect(Rect2(505,629,526,32),Color("ad542f"))
  draw_rect(Rect2(671,629,194,32),GOLD)
  draw_rect(Rect2(761+sin(heat)*263,622,14,46),Color.WHITE)
  label("Drücke E im goldenen Bereich für Trinkgeld",768,713,25)
 else:
  box(428,924,680,78)
  label(hint(),768,975,30,PAPER,title)
  box(31,933,369,62)
  label("WASD   Laufen     E   Aktion",216,974,24)
 if duration>0:
  box(480,815,576,76)
  label(note,768,864,26)

func run_test():
 for k in 6:
  for i in 300: _process(0.02)
  assert(phase==WAIT)
  pos=Vector2(768,666)
  use_station()
  assert(phase==WAIT)
  for i in 95: move_player(Vector2(side,0),0.02)
  assert(near() and abs(pos.x-chair.x)>60)
  use_station()
  assert(phase==TALK)
  use_station()
  for i in 36: move_player(Vector2.UP,0.02)
  for i in 200:
   if near(): break
   move_player(Vector2.RIGHT,0.02)
  use_station()
  assert(phase==PICK)
  for j in DISHES[recipe][1]: take(j)
  for i in 140:
   if near(): break
   move_player(Vector2.LEFT,0.02)
  use_station()
  assert(phase==COOK)
  for j in 3: use_station()
  assert(phase==CARRY and count==k)
  for i in 140:
   if abs(pos.x-(chair.x-side*125))<6: break
   move_player(Vector2.RIGHT if side==1 else Vector2.LEFT,0.02)
  for i in 27: move_player(Vector2.DOWN,0.02)
  use_station()
  assert(phase==EAT and count==k+1)
  for i in 370: _process(0.02)
  if phase==NIGHT: use_station()
 assert(coins==18)
 print("PASS 6 orders, movement, collision, service, rewards, 2 nights")
 get_tree().quit()
