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
const LAMPS = [Vector2(221,651),Vector2(428,651),Vector2(634,651),Vector2(834,651)]
const INK = Color("39192a")
const PAPER = Color("ffe6ad")
const GOLD = Color("ffbf53")
const POT = Vector2(318,411)
const TABLE = Vector2(1188,552)
const DOG = Vector2(1027,820)
const FILE = "user://abend.cfg"
var bg = preload("res://stube.png")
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
var stage = 0
var heat = 0.0
var stirs = 0
var perfect = 0
var note = ""
var duration = 0.0
var sparks = []
var fly = []
var hover = -1
var testing = "--test" in OS.get_cmdline_user_args()

func _ready():
 font.font_names = ["Trebuchet MS","Verdana"]
 title.font_names = ["Georgia","Cambria"]
 font.font_weight = 700
 title.font_weight = 700
 var cfg = ConfigFile.new()
 if not testing and cfg.load(FILE)==OK:
  for key in ["count","coins","lights","pet","muted","perfect","stage"]:
   set(key,cfg.get_value("game",key,get(key)))
 if testing:
  run_test()
 if "--preview" in OS.get_cmdline_user_args():
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png("res://../Vorschau.png")
  get_tree().quit()

func save_game():
 if testing: return
 var cfg = ConfigFile.new()
 for key in ["count","coins","lights","pet","muted","perfect"]:
  cfg.set_value("game",key,get(key))
 cfg.set_value("game","stage",stage if stage>=3 else 0)
 cfg.save(FILE)

func dish():
 return DISHES[count % DISHES.size()]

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

func slot(i):
 return Vector2(110+i*120,913)

func hit(p):
 if Rect2(329,39,66,66).has_point(p): return 8
 if stage==4:
  if Rect2(563,624,410,84).has_point(p): return 9
  return -1
 if p.distance_to(DOG)<99: return 6
 if Rect2(1130,889,365,101).has_point(p): return 7
 if stage==3:
  if Rect2(990,395,406,303).has_point(p): return 5
  return -1
 if stage==0:
  for i in 4:
   if p.distance_to(slot(i))<56: return i
 if Rect2(194,248,255,255).has_point(p): return 4
 if stage==1 and Rect2(575,869,414,109).has_point(p): return 4
 return -1

func _input(e):
 if e is InputEventMouseButton and e.pressed and e.button_index==1:
  act(hit(get_local_mouse_position()))
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_F11: DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
   KEY_1,KEY_2,KEY_3,KEY_4: act(e.keycode-KEY_1)
   KEY_SPACE,KEY_ENTER: act(9 if stage==4 else (5 if stage==3 else 4))
   KEY_M: act(8)
   KEY_H: act(6)
   KEY_L: act(7)

func act(id):
 if id<0: return
 duration=0
 if id==8:
  muted=not muted
  chime(700)
  save_game()
  return
 if stage==4:
  if id==9:
   pet=false
   stage=0
   chime(523)
   save_game()
  return
 if id==6:
  burst(DOG)
  chime(830)
  if not pet:
   coins+=1
   pet=true
   tell("Milo findet eine Münze!  +1")
   save_game()
  else: tell("Milo wedelt im Schlaf.")
 elif id==7:
  if lights==4: tell("Alle Laternen leuchten!")
  elif coins<5: tell("Eine Laterne kostet 5 Münzen.")
  else:
   coins-=5
   burst(LAMPS[lights])
   lights+=1
   chime(1046)
   save_game()
 elif stage==0 and id<4:
  if id not in dish()[1]:
   tell(NAMES[id]+" brauchen wir heute nicht.")
   chime(190)
  elif id not in selected:
   selected.append(id)
   fly.append([slot(id),POT,id,0.0])
   chime(440+selected.size()*100)
 elif id==4 and stage==0:
  if selected.size()!=dish()[1].size():
   tell("Wähle die Zutaten vom Rezept.")
  else:
   stage=1
   heat=0
   stirs=0
   perfect=0
   chime(320)
 elif stage==1 and id==4:
  if absf(sin(heat))<0.37:
   perfect+=1
   burst(POT)
  stirs+=1
  chime(400+stirs*95)
  heat=-1.57
  if stirs==3:
   stage=2
   fly.append([POT,TABLE,4,0.0])
 elif stage==3 and id==5:
  stage=4 if count%3==0 else 0
  chime(760)
  save_game()

func _process(delta):
 t+=delta
 heat+=delta*2.3
 duration-=delta
 hover=hit(get_local_mouse_position())
 Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if hover>=0 else Input.CURSOR_ARROW)
 for s in sparks.duplicate():
  s[0]+=s[1]*delta
  s[1].y+=delta*290
  s[2]-=delta
  if s[2]<=0: sparks.erase(s)
 for f in fly.duplicate():
  f[3]+=delta*(1.3 if f[2]==4 else 2.2)
  if f[3]>=1:
   fly.erase(f)
   burst(f[1])
   if f[2]==4:
    stage=3
    coins+=3+perfect
    selected.clear()
    count+=1
    chime(880)
    save_game()
 queue_redraw()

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

func _draw():
 draw_texture(bg,Vector2.ZERO)
 for i in lights:
  var a=LAMPS[i]
  draw_rect(Rect2(a.x-4,a.y-40,8,25),INK)
  draw_circle(a,28,INK)
  draw_circle(a,23,Color("e8791d"))
  draw_rect(Rect2(a.x-17,a.y-29,34,10),INK)
  draw_rect(Rect2(a.x-13,a.y-26,26,6),GOLD)
  glow(a,69+sin(t*3+i)*8)
  glitter(a,5)
 for p in [POT+Vector2(0,48),Vector2(605,523),Vector2(890,169),Vector2(1130,550),Vector2(1239,550)]:
  glow(p,86+sin(t*4+p.x)*8)
 for i in 28:
  var p=Vector2(505+i*26+sin(t+i)*23,280+sin(t*0.6+i*7.9)*159)
  glitter(p,maxf(0,1.1+sin(t*2+i)))
 for i in 10:
  var u=fmod(t*0.47+i*0.1,1.0)
  var p=Vector2(319+sin(u*9+t)*17,373-u*160)
  draw_circle(p,7+u*12,Color(1,0.86,0.7,0.28*(1-u)))
 label("z",1106,781+sin(t*2)*4,23)
 label("Z",1124,758+sin(t*2)*6,19)
 box(38,36,282,70)
 label("Abend "+str(maxi(0,count-int(stage>=3))/3+1),119,81,28,PAPER,title)
 coin(Vector2(226,71))
 label(str(coins),271,81,28)
 box(329,39,66,66,GOLD if hover==8 else INK)
 var c=INK if hover==8 else PAPER
 draw_colored_polygon(PackedVector2Array([Vector2(344,65),Vector2(352,65),Vector2(362,56),Vector2(362,88),Vector2(352,79),Vector2(344,79)]),c)
 if muted: label("×",374,80,24,c)
 else:
  for r in [12,19]: draw_arc(Vector2(359,72),r,-0.75,0.75,12,c,3,true)
 if stage<3:
  box(1133,36,367,211,PAPER,INK)
  label("BESTELLUNG   "+str(count%3+1)+" / 3",1316,78,22,Color("964128"))
  label(dish()[0],1316,121,34,INK,title)
  for i in dish()[1].size():
   var j=dish()[1][i]
   var p=Vector2(1316+(i-(dish()[1].size()-1)*0.5)*105,182)
   draw_circle(p,43,Color("ad6031"))
   draw_circle(p,39,Color("ffeecb"))
   icon(j,p,74)
   if j in selected:
    draw_circle(p+Vector2(29,25),17,Color("547034"))
    draw_polyline(PackedVector2Array([p+Vector2(20,25),p+Vector2(27,32),p+Vector2(39,18)]),Color.WHITE,5)
 if stage==0:
  box(38,844,504,145)
  for i in 4:
   var p=slot(i)
   box(p.x-53,p.y-54,106,108,Color("f4c27e") if hover!=i else PAPER,Color("98c969") if i in selected else Color("ad562d"))
   icon(i,p-Vector2(0,7 if hover!=i else 13),83)
   label(str(i+1),p.x,p.y+46,20,INK)
  var ready=selected.size()==dish()[1].size()
  if ready:
   draw_arc(POT,86+sin(t*5)*5,0,TAU,64,GOLD,5,true)
   box(197,251,242,58)
   label("Kochen",318,290,27)
  box(566,891,432,82)
  label(NAMES[hover] if hover in [0,1,2,3] else ("Kessel anklicken" if ready else "Wähle die Zutaten"),782,942,29,PAPER,title)
 elif stage==1:
  box(567,848,443,140)
  label("Rühren   "+str(stirs)+" / 3",788,895,29,PAPER,title)
  draw_rect(Rect2(602,923,372,31),Color("ad542f"))
  draw_rect(Rect2(719,923,138,31),GOLD)
  draw_rect(Rect2(781+sin(heat)*186,915,14,47),Color.WHITE)
  box(112,189,428,66)
  label("Im goldenen Feld klicken",326,232,26)
 elif stage==3:
  box(861,292,633,126,PAPER,INK)
  label(DISHES[(count-1)%6][2],1177,347,27,INK,title)
  label("+"+str(3+perfect)+" Münzen",1177,390,25,Color("903b27"))
  box(1039,611,302,66,GOLD if hover==5 else INK)
  label("Weiter",1190,655,28,INK if hover==5 else PAPER)
 box(1130,889,365,101,Color("672d2d") if hover==7 else INK)
 label("Laternen   "+str(lights)+" / 4",1313,931,26,PAPER,title)
 label("Anzünden für 5 Münzen" if lights<4 else "Lichterfest!",1313,965,22,GOLD)
 if duration>0 or hover==6:
  box(455,687,626,69)
  label(note if duration>0 else "Milo streicheln",768,732)
 for f in fly:
  var p=f[0].lerp(f[1],f[3])-Vector2(0,200*sin(f[3]*PI))
  icon(f[2],p,110)
 for s in sparks: glitter(s[0],s[2]*3)
 if stage==4:
  draw_rect(Rect2(0,0,1536,1024),Color("1b0e24af"))
  box(380,273,776,477,PAPER,INK)
  icon(4,Vector2(768,356),138)
  label("Feierabend",768,473,53,INK,title)
  label("Heute hast du drei Suppen serviert.",768,535,30,INK)
  label("%d Münzen   ·   %d von 4 Laternen" % [coins,lights],768,583,26,Color("963f26"))
  box(563,624,410,84,Color("843632") if hover==9 else INK)
  label("Nächster Abend",768,677,32,PAPER,title)

func run_test():
 for i in 6:
  for j in dish()[1]: act(hit(slot(j)))
  act(hit(POT))
  assert(stage==1)
  for j in 3: act(4)
  _process(1.0)
  assert(stage==3 and count==i+1)
  act(hit(TABLE))
  if stage==4: act(9)
 for i in 4: act(7)
 assert(lights==4 and stage==0)
 print("PASS 6 recipes, 2 evenings, 4 lights")
 get_tree().quit()

