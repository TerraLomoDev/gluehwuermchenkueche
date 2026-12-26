extends Node2D
const Figuren=preload("res://figuren.gd")
const INK=Color("39192a")
const PAPER=Color("ffe6ad")
const GOLD=Color("ffbf53")
const FILE="user://lichtung.cfg"
const SEASONS=["Frühling","Sommer","Herbst","Winter"]
const GUESTS=["Otto","Ida","Finn","Luna","Bruno","Maja"]
const SKY=["Klar","Regen","Gewitter","Klar","Regen","Klar","Schnee","Schnee"]
const DOOR=Vector2(768,940)
const STOVE=Vector2(300,466)
const PANTRY=Vector2(1150,466)
const DOG=Vector2(1270,882)
const LAMPS=[Vector2(490,135),Vector2(736,92),Vector2(978,129),Vector2(820,129)]
const OBSTACLES=[Rect2(0,554,340,175),Rect2(1197,554,400,175),Rect2(0,810,408,250),Rect2(1154,845,400,200),Rect2(516,869,150,160),Rect2(870,869,145,160)]
var pos=Vector2(624,666)
var face="south"
var walking=false
var step=0.0

var data={"day":1,"coins":8,"order":-1,"meal":-1,"served":0,"basket":0,"moon":false,"hearts":{},"pantry":1,"garden":{},"unlocked":[0,1,2,3,4,5],"hour":15.0,"lights":0,"prep":-1,"letters":[],"fireflies":0,"decor":{},"floor":0,"paper":0,"music":true,"bonus":0}
var font=SystemFont.new()
var title=SystemFont.new()
var t=0.0
var muted=false
var duration=0.0
var note=""
var sparks=[]
var sprites={}
var testing="--test" in OS.get_cmdline_user_args() or "--preview" in OS.get_cmdline_user_args()
var room=Sprite2D.new()
var ambience=preload("res://abendlicht.gd").new()
var inn=preload("res://dorfleben.gd").new()
var field=preload("res://draussen.gd").new()
var book=preload("res://kochbuch.gd").new()
var decor=preload("res://deko.gd").new()
var soundscape=preload("res://klang.gd").new()
var houses=preload("res://haeuser.gd").new()
var outside=false
var modal=""
var timer=0.0
var night=0.0
var page=0
var chosen=-1
var fly=Vector2.ZERO
var tip_time=0.0
var happy=-1.0
var shader_material=ShaderMaterial.new()
var letters=[
 "Der See war still. Deine Suppe hat mich aufgewärmt.",
 "Ein Stück Apfelkuchen für den Heimweg wäre fein!",
 "Beim nächsten Waldspaziergang denke ich an dich.",
 "Der Mondtee hat sogar die Sterne zum Leuchten gebracht.",
 "So viel Kraft gibt mir sonst nur ein freier Tag.",
 "Die Bienen würden deine Honigmilch lieben."
]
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
 duration = 3.8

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



func _ready():
 get_tree().auto_accept_quit=false
 font.font_names=["Trebuchet MS","Verdana"]
 title.font_names=["Georgia","Cambria"]
 font.font_weight=700
 title.font_weight=700
 for d in ["north","east","south","west"]:
  sprites[d]=Figuren.sprite("leni",d)
  if d!="west":
   for i in 6: sprites[d+str(i)]=Figuren.sprite("leni",d,i)
 var cfg=ConfigFile.new()
 if not testing:
  if cfg.load(FILE)==OK:
   data.merge(cfg.get_value("game","state",{}),true)
   muted=cfg.get_value("game","mute",false)
  elif cfg.load("user://abend.cfg")==OK:
   data.coins+=cfg.get_value("game","coins",0)
   data.lights=cfg.get_value("game","lights",0)
   var total=cfg.get_value("game","count",0)
   data.day=1+int(total/3)
   data.served=int(total)%3
   muted=cfg.get_value("game","muted",false)
 if not testing: AudioServer.set_bus_mute(0,muted)
 calendar()
 room.centered=false
 room.texture=preload("res://gaststube.png")
 shader_material.shader=preload("res://stube.gdshader")
 room.material=shader_material
 for pair in [[room,-6],[ambience,-5],[field,-4],[houses,-3],[decor,-3],[inn,-2],[book,5],[soundscape,0]]:
  pair[0].z_index=pair[1]
  add_child(pair[0])
 field.visible=false
 for m in [inn,field,book]: m.message.connect(tell)
 inn.bell.connect(func(): effect("glocke"))
 inn.served.connect(delivered)
 field.enter.connect(change_scene)
 field.visit.connect(visit_house)
 houses.setup(self)
 field.effect.connect(effect)
 book.effect.connect(effect)
 book.prepared.connect(func(id): data.prep=id; tell("Zum Kessel links oben"); save_game())
 book.cooked.connect(cooked)
 for m in [inn,field,book,decor]: m.configure(data)
 if not testing:
  ambience.start()
  soundscape.start(data)
 if "--test" in OS.get_cmdline_user_args(): call_deferred("test_game")
 if "--preview" in OS.get_cmdline_user_args(): call_deferred("snapshots")
 if "--check-audio" in OS.get_cmdline_user_args():
  await get_tree().create_timer(4.0).timeout
  shutdown()

func calendar():
 var d=int(data.day-1)%8
 data.season=SEASONS[int(d/2)]
 data.weather=SKY[d]
 data.moon=d%2==1

func save_game():
 if testing: return
 var cfg=ConfigFile.new()
 cfg.set_value("game","state",data)
 cfg.set_value("game","mute",muted)
 cfg.save(FILE)

func _notification(what):
 if what==NOTIFICATION_WM_CLOSE_REQUEST and is_inside_tree(): shutdown()

func shutdown():
 if not is_processing(): return
 save_game()
 set_process(false)
 set_process_input(false)
 for p in find_children("*","AudioStreamPlayer",true,false): p.stop()
 await get_tree().create_timer(0.25).timeout
 get_tree().quit()

func effect(kind):
 if muted or testing: return
 match kind:
  "chop": ambience.sound(preload("res://schritt.wav"),-4).pitch_scale=1.6
  "stir","water": chime(325)
  "glocke","holz","wind","schnarchen": soundscape.fx(kind)
  "done": chime(830)
  _: chime(560)

func delivered(n,reward):
 happy=0.8
 if not muted and not testing: ambience.sound(preload("res://teller.wav"),-5)
 data.coins+=data.bonus
 var id=GUESTS.find(n)
 if id>=0 and not id in data.letters: data.letters.append(id)
 if id>=0 and data.hearts[n]>=3 and id+6 not in data.unlocked:
  data.unlocked.append(id+6)
 if data.bonus>0: tell("%s bedankt sich!   +%d Münzen inkl. Trinkgeld"%[n,reward+data.bonus])
 data.bonus=0
 burst(pos)
 save_game()

func cooked(id,bonus):
 data.prep=-1
 burst(pos)
 if id==data.order:
  data.meal=id
  data.bonus=bonus+mini(1,data.fireflies)
  tell("Serviere "+book.recipe_name(id)+" am Tisch.")
 else:
  data.coins+=2+bonus
  tell("Außer Haus verkauft   +%d Münzen"%(2+bonus))
 save_game()

func change_scene():
 outside=not outside
 field.visible=outside
 for n in [room,inn,ambience,decor]: n.visible=not outside
 pos=field.spawn_point() if outside else Vector2(769,853)
 face="south" if outside else "north"
 effect("holz")
 duration=0
 save_game()

func visit_house(i):
 field.visible=false
 houses.open(i)
 pos=Vector2(768,789)
 face="north"
 walking=false
 duration=0
 effect("holz")

func leave_house():
 pos=field.STEPS[houses.index]
 face="south"
 houses.visible=false
 houses.index=-1
 field.visible=true
 field.tick(0,pos)
 duration=0
 effect("holz")

func can_walk(p):
 if houses.visible: return houses.valid(p)
 if outside: return field.valid(p)
 if not Rect2(129,465,1280,463).has_point(p): return false
 for r in OBSTACLES:
  if r.has_point(p): return false
 return true

func move_player(v,dt):
 var old=pos
 if v.length()>0:
  face=("east" if v.x>0 else "west") if abs(v.x)>abs(v.y) else ("south" if v.y>0 else "north")
  for axis in 2:
   var p=pos
   p[axis]+=v[axis]*dt*350
   if can_walk(p): pos=p
 walking=old!=pos
 if walking: step+=old.distance_to(pos)/29.0

func _process(dt):
 t+=dt
 if happy>0:
  happy-=dt
  if happy<=0 and not muted and not testing and not outside: soundscape.fx("genuss")
 duration-=dt
 timer+=dt
 var free=modal=="" and not book.active
 walking=false
 if free:
  data.hour=minf(23.95,data.hour+dt*0.04)
  var v=Vector2(int(Input.is_key_pressed(KEY_D))-int(Input.is_key_pressed(KEY_A)),int(Input.is_key_pressed(KEY_S))-int(Input.is_key_pressed(KEY_W)))
  v+=Input.get_vector("ui_left","ui_right","ui_up","ui_down")
  move_player(v.normalized(),minf(dt,0.05))
  if houses.visible: houses.advance(dt,pos)
  elif outside: field.tick(dt,pos)
  else:
   inn.tick(dt,pos)
   if data.served>=3: night+=dt
   if night>7 and data.prep==-1: modal="night"
 if timer>12:
  timer=0
  save_game()
 if not outside:
  fly=Vector2(752+sin(t*0.62)*283,628+cos(t*0.98)*100)
  for key in ["hour","floor","paper","moon"]: shader_material.set_shader_parameter("u_"+key,float(data[key]))
  shader_material.set_shader_parameter("wet",data.weather in ["Regen","Gewitter"])
  decor.tick(t)
 decor.preview=chosen if modal=="place" else -1
 ambience.weather=data.weather
 ambience.tick(dt,pos,step,book.active and data.prep>=0,muted,outside)
 if not testing: soundscape.tick(dt,outside and not houses.visible,muted,pos,not outside and inn.snooze and pos.distance_to(inn.pup)<340)
 for s in sparks.duplicate():
  s[0]+=s[1]*dt
  s[1].y+=dt*290
  s[2]-=dt
  if s[2]<=0: sparks.erase(s)
 queue_redraw()

func by_pantry():
 return pos.distance_to(PANTRY)<158 or (data.decor.has(8) and pos.distance_to(data.decor[8])<126)

func hint():
 if houses.visible: return houses.prompt(pos)
 if outside and field.fishing>=0: return field.prompt(pos)
 if outside: return "E   "+field.prompt(pos) if field.prompt(pos)!="" else "Erkunde Wald, Steg und Garten"
 if pos.distance_to(DOOR)<110: return "E   Nach draußen"
 if data.order==-1 and inn._close(pos)!=null: return inn.prompt(pos)
 if by_pantry() and data.prep<0 and data.meal<0:
  return "E   Zutaten wählen" if data.order>=0 else "E   Frei experimentieren"
 if pos.distance_to(STOVE)<160 and data.prep>=0: return "E   Zubereiten"
 var s=inn.prompt(pos)
 if s!="": return s
 if pos.distance_to(fly)<100 and data.hour>=17 and tip_time<t: return "E   Glühwürmchen fangen"
 if data.meal>=0: return "Serviere bei "+GUESTS[data.order]
 if data.prep>=0: return "Zum Herd links oben"
 if data.order>=0: return "Zum Vorrat rechts oben"
 return "Die Gäste gehen nach Hause" if data.served==3 else "Begrüße einen Gast am Tisch"

func interact():
 duration=0
 if houses.visible:
  if houses.at_door(pos): leave_house()
  elif pos.distance_to(houses.npc)<189:
   face="east" if pos.x<houses.npc.x else "west"
   houses.facing="west" if face=="east" else "east"
   walking=false
   houses.moving=false
   modal="talk"
   houses.reply=[]
   houses.focus=0
   houses.queue_redraw()
   effect("pick")
  else: tell(hint())
 elif outside: field.interact(pos)
 elif pos.distance_to(DOOR)<110: change_scene()
 elif data.order==-1 and inn._close(pos)!=null: inn.interact(pos)
 elif by_pantry() and data.prep<0 and data.meal<0:
  book.open_pantry(data.order)
 elif pos.distance_to(STOVE)<160 and data.prep>=0:
  book.open_stove(data.prep)
 elif inn.interact(pos): pass
 elif pos.distance_to(fly)<100 and data.hour>=17 and tip_time<t:
  data.fireflies+=1
  data.coins+=1
  tip_time=t+11
  burst(fly)
  tell("Glühwürmchen im Glas   +1 Münze")
  chime(977)
 else: tell(hint())
 save_game()

func next_day():
 data.day+=1
 data.hour=10.0
 data.served=0
 data.order=-1
 data.meal=-1
 data.prep=-1
 night=0
 modal=""
 pos=Vector2(768,789)
 calendar()
 inn.tick(0.001,pos)
 save_game()
 tell("Guten Morgen!   "+data.season+"   ·   "+data.weather)

func _input(e):
 if modal=="talk" and not (e is InputEventKey and e.keycode in [KEY_M,KEY_F11]):
  houses.handle(e)
  return
 if book.active and not (e is InputEventKey and e.keycode in [KEY_M,KEY_F11,KEY_N]):
  book.handle(e)
  return
 if e is InputEventMouseButton and e.pressed and e.button_index==1:
  var p=get_local_mouse_position()
  if modal=="shop" and p.y>=237 and p.y<777:
   purchase(int((p.y-237)/90)+(6 if p.x>768 else 0))
  elif modal=="place" and Rect2(95,124,1346,767).has_point(p):
   if chosen in [7,8] and not Rect2(448,500,637,305).has_point(p):
    tell("Stelle das Möbel auf den freien Boden in der Mitte.")
    return
   duration=0
   if not data.decor.has(chosen): data.coins-=decor.COST[chosen]
   data.decor[chosen]=p.snapped(Vector2(8,8))
   if chosen==7: inn.seat_extra()
   modal=""
   burst(p)
   save_game()
  elif modal=="night": next_day()
  elif modal=="": interact()
  return
 if not e is InputEventKey or not e.pressed or e.echo: return
 var k=e.keycode
 if k==KEY_F11:
  DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==3 else DisplayServer.WINDOW_MODE_FULLSCREEN)
  return
 if k==KEY_M:
  muted=not muted
  AudioServer.set_bus_mute(0,muted)
  tell("Ton aus" if muted else "Ton an")
  save_game()
  return
 if modal=="night":
  if k in [KEY_ENTER,KEY_E,KEY_SPACE]: next_day()
  return
 if modal!="":
  if k in [KEY_ESCAPE,KEY_TAB,KEY_J,KEY_H,KEY_I]: modal=""
  elif modal=="letters": page=posmod(page+(-1 if k in [KEY_A,KEY_LEFT] else 1),6)
  elif modal=="shop":
   if k==KEY_K: data.basket=(data.basket+1)%3
   elif k>=KEY_1 and k<=KEY_9: purchase(k-KEY_1)
   elif k==KEY_0: purchase(9)
  save_game()
  return
 if outside and field.fishing>=0 and k==KEY_ESCAPE:
  field.fishing=-1
  duration=0
  return
 match k:
  KEY_E,KEY_ENTER,KEY_SPACE: interact()
  KEY_F:
   if not outside: inn.feed(pos)
  KEY_J: modal="letters"
  KEY_I:
   if not outside: modal="shop"
  KEY_H,KEY_TAB,KEY_ESCAPE: modal="help"
  KEY_B: book.open_book()
  KEY_T:
   data.hour=minf(data.hour+2,23.95)
   tell("Du hast dich ein wenig ausgeruht.")
  KEY_N:
   data.music=not data.music
   tell("Musik an" if data.music else "Musik aus")
  KEY_L:
   if data.coins>=5 and data.lights<4:
    data.coins-=5
    burst(LAMPS[data.lights])
    data.lights+=1
    chime(880)
   else: tell("Alle Laternen leuchten" if data.lights>=4 else "Eine Laterne kostet 5 Münzen.")
 save_game()

func purchase(i):
 if i<0 or i>11: return
 if i>=10:
  var key="floor" if i==10 else "paper"
  data[key]=(data[key]+1)%3
 elif data.decor.has(i) or data.coins>=decor.COST[i]:
  chosen=i
  modal="place"
 else: tell("Dafür fehlen noch Münzen.")
 save_game()

func hero():
 var dir=face
 var flip=walking and dir=="west"
 if flip: dir="east"
 var tex=sprites[dir+str(int(step)%6)] if walking else sprites[face]
 var scale_factor=Figuren.OUTDOOR_SCALE if outside and not houses.visible else 3.0
 draw_set_transform(pos,0,Vector2(1,0.27))
 draw_circle(Vector2.ZERO,scale_factor*14,Color("39132977"))
 draw_set_transform(pos.round(),0,Vector2(-1 if flip else 1,1)*scale_factor)
 draw_texture(tex,Vector2(-34,-58 if walking else -58+sin(t*3)*0.6))
 draw_set_transform(Vector2.ZERO)
 if data.meal>=0:
  var p=pos+Vector2(-45 if face=="west" else 45,-55)
  if outside and not houses.visible: p=pos+(p-pos)*0.55
  book.draw_food(data.meal,p,roundi(scale_factor*27))
  for i in 12:
   var u=fmod(t*0.68+i/12.0,1.0)
   draw_rect(Rect2(p+Vector2(sin(t*3+u*6)*9,-u*66-23),Vector2(6,7)),Color(1,0.94,0.77,sin(u*PI)*0.5))
 elif data.prep>=0:
  book.draw_food(data.prep,pos-Vector2(0,61*scale_factor),19*scale_factor)

func magic():
 for i in data.lights:
  glow(LAMPS[i],92)
  glitter(LAMPS[i],5)
 if data.hour>=17 and tip_time<t:
  glow(fly,46)
  glitter(fly,4)
 if fmod(t,16)<1.0 and data.hour>=18:
  var star=Vector2(673+172*fmod(t,16),213+62*fmod(t,16))
  draw_line(star-Vector2(26,9),star,PAPER,2)
  glitter(star,2)
 if data.hour>18 and int(t/25)%2==1:
  var p=Vector2(731,306)
  draw_circle(p,22,INK)
  for s in [-1,1]:
   draw_colored_polygon(PackedVector2Array([p+Vector2(4*s,-14),p+Vector2(19*s,-29),p+Vector2(21*s,-4)]),INK)
   draw_rect(Rect2(p+Vector2(9*s-3,-7),Vector2(6,2 if sin(t*3)>0.88 else 7)),GOLD)
 if data.fireflies>0:
  var p=Vector2(523+cos(t*1.6)*39,308+sin(t*2)*16)
  glow(p,60)
  draw_circle(p,19,PAPER)
  for i in 4: draw_circle(p+Vector2(i*9-14,13+sin(t*5+i)*3),6,PAPER)
  for s in [-1,1]: draw_circle(p+Vector2(s*6,-2),3,INK)

func _draw():
 if not outside: magic()
 hero()
 if not outside and data.order>=0 and data.meal<0:
  var mark=(STOVE if data.prep>=0 else PANTRY)-Vector2(0,229+sin(t*4)*6)
  draw_circle(mark,31,INK)
  draw_circle(mark,26,GOLD)
  label("!",mark.x,mark.y+11,34,INK,title)
 for s in sparks: glitter(s[0],s[2]*3)
 box(24,22,445,82)
 label("%s  ·  Tag %d"%[data.season,data.day],164,58,27,PAPER,title)
 label("%02d:%02d    %s"%[int(data.hour),int(data.hour*60)%60,data.weather],164,88,21,GOLD)
 coin(Vector2(320,61))
 label(str(data.coins),370,70,25)
 draw_texture_rect(preload("res://kraut.png"),Rect2(392,42,38,38),false)
 label(str(data.pantry),444,69,21)
 box(1127,22,385,82)
 if houses.visible: label(field.HOUSE_NAMES[houses.index],1319,73,27,PAPER,title)
 elif data.order>=0:
  label(GUESTS[data.order]+"   ·   "+book.recipe_name(data.order),1319,72,26,PAPER,title)
 else: label(("Gäste   %d / 3"%data.served) if not outside else "Am Glühwürmchensee",1319,73,28,PAPER,title)
 if modal=="" and not book.active:
  box(24,943,290,61)
  label("WASD    ·    H   Hilfe",169,983,23)
  box(340,924,856,80)
  var txt=hint()
  label(txt,768,975,mini(29,int(1340.0/maxi(1,txt.length()))),PAPER,title)
  box(1221,943,291,61)
  label("B   Buch    ·    J   Post",1366,983,23)
  if not outside:
   label("I   Einrichten",1320,138,22)
  elif data.neighbors.errand in [1,2]:
   box(1110,116,398,53)
   label("Tee zu Benno bringen" if data.neighbors.errand==1 else "Löffel zu Rosa bringen",1309,152,23)
 if modal=="talk": houses.draw_talk()
 elif modal=="place":
  box(311,920,914,75)
  label(decor.NAMES[chosen]+" platzieren   ·   Klick zum Setzen   ·   Esc zurück",768,968)
  var p=get_local_mouse_position()
  draw_arc(p,41,0,TAU,32,PAPER,3)
 elif modal!="":
  draw_rect(Rect2(0,0,1536,1024),Color("190f24aa"))
  box(209,120,1118,766,PAPER,INK)
  if modal=="shop":
   label("Deine Gaststube",768,198,45,INK,title)
   for i in 12:
    var x=267+int(i/6)*520
    var y=237+(i%6)*90
    box(x,y,480,72)
    var s=decor.NAMES[i] if i<10 else ("Boden wechseln" if i==10 else "Tapete wechseln")
    var cost="frei" if i>=10 else ("bewegen" if data.decor.has(i) else str(decor.COST[i])+" Münzen")
    label(s,x+157,y+46,26)
    label(cost,x+395,y+46,22,GOLD)
   label("Anklicken zum Einrichten    ·    K   Milos Korb    ·    Esc   Zurück",768,841,24,INK)
  elif modal=="letters":
   label("Post aus dem Dorf",768,237,53,INK,title)
   label(GUESTS[page]+"     ♥  "+str(data.hearts.get(GUESTS[page],0))+" / 5",768,362,37,Color("993732"),title)
   label(letters[page] if page in data.letters else "Noch kein Brief. Serviere das Lieblingsgericht!",768,493,29,INK,title)
   label("Familienrezept  ·  "+book.recipe_name(6+page) if data.hearts.get(GUESTS[page],0)>=3 else "Mit drei Herzen verrate ich dir ein Familienrezept.",768,564,25,Color("903826"))
   label("Milo   ♥  %d / 5      ·      Glühwürmchen   %d"%[data.hearts.get("Milo",0),data.fireflies],768,649,26,INK)
   label("A / D   Blättern      ·      Esc   Zurück",768,801,27,INK)
  elif modal=="night":
   label("Feierabend",768,324,58,INK,title)
   label("Drei glückliche Gäste und ein leerer Kessel.",768,456,34,INK)
   label("%d Münzen   ·   %d Rezepte   ·   %d Briefe"%[data.coins,data.unlocked.size(),data.letters.size()],768,552,28,INK)
   box(510,668,516,91)
   label("E    Nächster Morgen",768,726,32)
  else:
   label("Glühwürmchenküche",768,203,48,INK,title)
   var rows=["WASD oder Pfeile     Laufen       ·       E     Interagieren","Gast begrüßen → Vorrat rechts → Herd links → Gast","Ohne Auftrag kannst du am Vorrat neue Rezepte entdecken.","Hausbeet links vom Eingang   ·   Am Steg dreimal im Grün treffen","B   Kochbuch     ·     J   Briefe und Freundschaft     ·     F   Milo füttern","I   Einrichten      ·      L   Laterne kaufen (5 Münzen)","M   Ton     ·     N   Musik     ·     F11   Vollbild","T   Zwei Stunden ruhen      ·      Drei Gäste pro Tag","Esc   Zurück"]
   for i in rows.size(): label(rows[i],768,284+i*65,26,INK)
 if duration>0 and not book.active:
  box(199,795,1138,78)
  label(note,768,845,mini(27,int(1840.0/maxi(note.length(),1))))

func test_game():
 for day in 2:
  if day==1:
   data.decor[7]=Vector2(995,661)
   inn.seat_extra()
  for i in 3:
   for j in 470: inn.tick(0.03,pos)
   pos=inn.goal()
   pos.x+=-116 if pos.x>768 else 116
   interact()
   var id=data.order
   assert(id>=0)
   var cfg=ConfigFile.new()
   cfg.set_value("game","state",data)
   var result=cfg.save("user://integration_test.cfg")
   assert(result==OK)
   var restored=ConfigFile.new()
   var status=restored.load("user://integration_test.cfg")
   assert(status==OK and restored.get_value("game","state")==data)
   pos=PANTRY
   interact()
   for item in book.SETS[id]: book.action(item)
   for j in 3: book.action(-1)
   assert(data.prep==id)
   pos=STOVE
   interact()
   for j in 5: book.action(-1)
   assert(data.meal==id)
   pos=inn.goal()
   pos.x+=-116 if pos.x>768 else 116
   interact()
   assert(data.served==i+1)
  next_day()
 change_scene()
 assert(outside and field.valid(pos))
 data.order=2
 var start_coins=data.coins
 for i in [0,1,0]:
  walk_to(field.STEPS[i])
  interact()
  assert(houses.visible and houses.index==i and can_walk(pos))
  walk_to(houses.npc+Vector2(0,116))
  interact()
  assert(modal=="talk")
  houses.answer(2)
  houses.answer(0)
  houses.answer(3)
  walk_to(houses.DOOR)
  interact()
  assert(not houses.visible and pos==field.STEPS[i] and field.valid(pos))
 assert(data.neighbors.errand==3 and data.coins==start_coins+5)
 assert(data.hearts.Rosa==1 and data.hearts.Benno==1 and data.order==2)
 test_outdoors()
 walk_to(field.spawn_point())
 print("PASS both houses, errands, return routes, friendship, active order")
 interact()
 assert(not outside)
 assert(data.letters.size()==6)
 print("PASS 6 guests, meals, two days, outside round trip, post")
 get_tree().quit()

func test_outdoors():
 var stock=data.pantry
 data.weather="Klar"
 for i in 2:
  walk_to(field.PATCH+Vector2(-56+112*i,65))
  interact()
  assert(data.garden.plots[i].growth==0)
  if i==1: data.weather="Regen"
  else: interact()
  field.tick(16,pos)
  interact()
  assert(data.pantry==stock+2*(i+1))
 walk_to(field.PIER)
 interact()
 field.tick(field.BITE,pos)
 for i in 3:
  interact()
  field.tick(2.0/0.72,pos)
 assert(field.fishing<0 and data.garden.catch_count==0)
 interact()
 field.tick(field.BITE,pos)
 for i in 3:
  for j in 400:
   if absf(field._marker()-field.target_x)<0.02 and field.cooldown<=0: break
   field.tick(0.01,pos)
  interact()
 assert(field.fishing<0 and data.garden.catch_count==1 and data.pantry==stock+5)
 print("PASS house garden, watering, rain, fishing, retry, rewards")

func walk_to(destination):
 var start=pos
 var queue=[start]
 var prev={start:start}
 var goal=start
 for current in queue:
  if current.distance_to(destination)<12:
   goal=current
   break
  for v in [Vector2.LEFT,Vector2.UP,Vector2.DOWN,Vector2.RIGHT]:
   var p=current+v*10
   if not prev.has(p) and can_walk(p):
    prev[p]=current
    queue.append(p)
 assert(goal.distance_to(destination)<12)
 pos=goal

func snapshots():
 if "--see" in OS.get_cmdline_user_args():
  for mode in ["Hausbeet","Angelspiel"]:
   if mode=="Hausbeet":
    change_scene()
    for plot in data.garden.plots:
     plot.growth=1
     plot.wet=true
    pos=field.PATCH+Vector2(62,78)
   else:
    pos=field.PIER
    interact()
    field.tick(2.4,pos)
   queue_redraw()
   await get_tree().process_frame
   await RenderingServer.frame_post_draw
   get_viewport().get_texture().get_image().save_png("res://../"+mode+".png")
  get_tree().quit()
  return
 for i in 230: inn.tick(0.03,pos)
 for mode in ["Stube","Dorf","Rosa","Gespraech","Benno","Kochbuch","Einrichten"]:
  if mode=="Dorf": change_scene()
  if mode=="Rosa": visit_house(0)
  if mode=="Gespraech":
   pos=houses.npc+Vector2(119,24)
   interact()
  if mode=="Benno":
   modal=""
   leave_house()
   visit_house(1)
  if mode=="Kochbuch":
   leave_house()
   change_scene()
   book.open_book()
  if mode=="Einrichten":
   book.close()
   modal="shop"
  queue_redraw()
  await get_tree().process_frame
  await RenderingServer.frame_post_draw
  get_viewport().get_texture().get_image().save_png("res://../"+mode+".png")
 get_tree().quit()

