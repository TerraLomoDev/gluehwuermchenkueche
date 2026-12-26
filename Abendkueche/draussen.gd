extends Node2D
# All map positions refer to the player's feet in 1536 by 1024 world units.
signal enter
signal visit(index:int)
const STEPS=[Vector2(1277,216),Vector2(1450,328)]
const HOUSE_NAMES=["Rosas Kräuterstube","Bennos Werkstatt"]
signal message(txt: String)
signal effect(kind: String)

const MAP = preload("res://ufer.png")
const MUSHROOM = preload("res://pilz.png")
const LEAVES = preload("res://kraut.png")
const TOMATO = preload("res://tomate.png")
const PUMPKIN = preload("res://kuerbis.png")
const Figuren=preload("res://figuren.gd")
const PATCH=Vector2(641,329)
const PLANTS=["Tomaten","Erdbeeren"]
const BITE=1.8
var hits=0
var misses=0
var target_x=0.0
var cooldown=0.0

func _marker():
 return pingpong((fishing-BITE)*0.72,1.0)

func _cast():
 if garden.catch_count>=3:
  message.emit("Morgen beißen sie wieder.")
  return
 if fishing<0:
  fishing=0.0
  hits=0
  misses=0
  cooldown=0.0
  target_x=randf_range(0.44,0.78)
  effect.emit("water")
  return
 if fishing<BITE or cooldown>0: return
 cooldown=0.25
 if absf(_marker()-target_x)<=0.15:
  hits+=1
  effect.emit("water")
  if hits==3:
   fishing=-1
   var species=["Forelle","Barsch","Saibling"][garden.catch_count]
   garden.catch_count+=1
   reward(PIER,1,1,species+" gefangen!  +1 Zutat, +1 Münze")
  else:
   target_x=randf_range(0.18,0.36) if target_x>=0.44 else randf_range(0.64,0.82)
 else:
  misses+=1
  if misses==3:
   fishing=-1
   message.emit("Entwischt! Wirf die Angel noch einmal aus.")

func _meter():
 var p=Vector2(566,694)
 draw_rect(Rect2(p-Vector2(24,62),Vector2(448,112)),INK)
 draw_rect(Rect2(p-Vector2(24,62),Vector2(448,112)),GOLD,false,3)
 draw_string(canvas_font,p+Vector2(0,-18),"Treffer   %d / 3       Fehlversuche   %d / 3"%[hits,misses],HORIZONTAL_ALIGNMENT_CENTER,400,23,MILK)
 draw_rect(Rect2(p,Vector2(400,26)),Color("984639"))
 draw_rect(Rect2(p+Vector2(400*target_x-60,0),Vector2(120,26)),Color("82cf65"))
 var x=p+Vector2(400*_marker(),-7)
 draw_rect(Rect2(x-Vector2(7,0),Vector2(14,40)),INK)
 draw_rect(Rect2(x-Vector2(4,0),Vector2(8,40)),MILK)

func _plant_prompt(i):
 var plot=garden.plots[i]
 if plot.harvest>=3: return "Die Reihe ruht bis morgen"
 if plot.growth<0: return PLANTS[i]+" säen"
 if plot.growth>=1: return PLANTS[i]+" ernten"
 if not plot.wet: return PLANTS[i]+" gießen"
 return PLANTS[i]+" · %d %%"%int(plot.growth*100)

func _tend(i):
 var plot=garden.plots[i]
 if plot.harvest>=3: return
 if plot.growth<0:
  plot.growth=0.0
  plot.wet=wet()
  effect.emit("pick")
 elif plot.growth>=1:
  plot.harvest+=1
  plot.growth=-1.0
  plot.wet=false
  reward(PATCH,2,0,PLANTS[i]+" geerntet!  +2 Zutaten")
 elif not plot.wet:
  plot.wet=true
  effect.emit("water")

func _patch():
 var corner=PATCH-Vector2(116,40)
 draw_rect(Rect2(corner+Vector2(-3,6),Vector2(238,85)),Color("49312488"))
 draw_rect(Rect2(corner,Vector2(232,80)),Color("53271c"))
 draw_rect(Rect2(corner+Vector2(3,3),Vector2(226,72)),Color("d78035"))
 draw_rect(Rect2(corner+Vector2(4,3),Vector2(224,4)),GOLD)
 for i in 2:
  var plot=garden.plots[i]
  var p=corner+Vector2(8+i*112,9)
  draw_rect(Rect2(p,Vector2(104,61)),Color("60301e") if plot.wet else Color("944422"))
  for j in 6:
   var q=p+Vector2(17+j%3*35,21+int(j/3)*30)
   draw_rect(Rect2(q-Vector2(14,5),Vector2(28,9)),Color("43162366"))
   draw_rect(Rect2(q+Vector2(7,4),Vector2(5,3)),Color("c97536"))
   if plot.growth<0: continue
   var size=16+plot.growth*25
   draw_texture_rect(TOMATO if i==0 and plot.growth>=1 else LEAVES,Rect2(q-Vector2(size/2,size*0.72),Vector2.ONE*size),false)
   if i==1 and plot.growth>=0.6:
    var berry=Color("f63b4e") if plot.growth>=1 else MILK
    for side in [-1,1]:
     var a=q+Vector2(side*7,-4)
     draw_rect(Rect2(a-Vector2(6,5),Vector2(12,10)),INK)
     draw_rect(Rect2(a-Vector2(4,3),Vector2(8,7)),berry)
     draw_rect(Rect2(a+Vector2(-2,4),Vector2(4,3)),berry)
     draw_rect(Rect2(a-Vector2(2,2),Vector2(2,2)),GOLD)
 _label_at(PATCH-Vector2(0,77),"Tomaten  |  Erdbeeren")

const GREET = ["Finn · Nach dem Regen leuchten hier die Pilze.", "Ida · Regen gießt dein Beet ganz von allein.", "Otto · Am Steg musst du warten, bis die Pose tanzt."]
const SECRET = ["Finn · Bei Vollmond lohnt sich ein Blick in den Wald.", "Ida · Kleine Lichter kannst du mit E einfangen.", "Otto · Die Forelle mag die ruhigen Stellen am Steg."]
const CROPS = {"Frühling":"Kräuter", "Sommer":"Tomaten", "Herbst":"Kürbisse", "Winter":"Winterkohl"}
const INK = Color("482535")
const GOLD = Color("ffce67")
const MILK = Color("fff1c8")
var state: Dictionary
var garden: Dictionary
var time = 0.0
var fishing = -1.0
var hero_pos = Vector2.ZERO
var splash = 0.0
var spark_pos = Vector2.ZERO
var canvas_font = SystemFont.new()
var ground:Sprite2D

func _prepare_ground():
 if ground!=null: return
 ground=Sprite2D.new()
 ground.texture=MAP
 ground.centered=false
 ground.scale=Vector2(1536,1024)/MAP.get_size()
 ground.show_behind_parent=true
 var shader=Shader.new()
 shader.code="""
shader_type canvas_item;
uniform float season=0.;
void fragment(){
 vec4 px=texture(TEXTURE,UV);
 vec3 c=px.rgb;
 float foliage=smoothstep(.04,.18,c.g-c.b)*(1.-smoothstep(.20,.42,c.r-c.g));
 float sun=dot(c,vec3(.27,.58,.15));
 vec3 leaves=c;
 if(season==0.){
  leaves=c*vec3(.82,1.08,1.12)+vec3(.01,.01,.04);
 }else if(season==2.){
  leaves=vec3(sun*1.35,sun*.81,sun*.28);
 }else if(season==3.){
  leaves=vec3(.88,.96,1.0)*(.36+.81*sun);
 }
 COLOR=vec4(mix(c,leaves,foliage),px.a);
}
"""
 var mat=ShaderMaterial.new()
 mat.shader=shader
 ground.material=mat
 add_child(ground)

func configure(data:Dictionary):
 state = data
 if not data.has("garden"): data.garden = {}
 garden = data.garden
 if not garden.has("plots"):
  garden.plots=[]
  for i in 2: garden.plots.append({"growth":-1.0,"wet":false,"harvest":0})
 canvas_font.font_names=["Trebuchet MS","Verdana"]
 canvas_font.font_weight=700
 texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
 _prepare_ground()
 _day_check()
 queue_redraw()

func _day_check():
 if ground!=null:
  ground.material.set_shader_parameter("season",float(["Frühling","Sommer","Herbst","Winter"].find(state.season)))
 if garden.get("date",0) == state.day: return
 if garden.get("crop","") != "": garden.growth = 1.0
 for plot in garden.plots:
  plot.harvest=0
  if plot.wet and plot.growth>=0: plot.growth=1.0
 garden.date = state.day
 garden.catch_count = 0
 garden.picked = []
 garden.greeted = false
 garden.harvest = 0
 garden.moonlit = false
 garden.firefly = false
 garden.rain = false
 fishing = -1.0

func wet():
 return state.weather in ["Regen","Gewitter"]

func tick(dt,hero:Vector2):
 hero_pos = hero
 time += dt
 splash = maxf(0.0,splash-dt)
 _day_check()
 if wet(): garden.rain = true
 if garden.get("crop","") != "":
  if wet(): garden.watered = true
  if garden.get("watered",false): garden.growth = minf(1.0,garden.growth + dt/9.0)
 for plot in garden.plots:
  if plot.growth<0: continue
  if wet(): plot.wet=true
  if plot.wet: plot.growth=minf(1,plot.growth+dt/15.0)
 cooldown=maxf(0,cooldown-dt)
 if fishing >= 0:
  if hero.distance_to(PIER)>=128.0: fishing=-1
  else:
   var before = fishing
   fishing += dt
   if before < BITE and fishing >= BITE: effect.emit("water")
 queue_redraw()

func night():
 return state.hour>=18.0

func firefly():
 return Vector2(791+sin(time*0.52)*95,681+cos(time*0.93)*52)

func luminous():
 return garden.rain or (state.moon and night())

func _nearest(hero:Vector2) -> String:
 for i in 2:
  if hero.distance_to(STEPS[i])<84: return "haus"+str(i)
 if absf(hero.x-PATCH.x)<156 and absf(hero.y-PATCH.y)<99 and hero.x<778:
  return "left" if hero.x<PATCH.x else "right"
 if hero.distance_to(DOOR)<116: return "home"
 if hero.distance_to(PIER)<128: return "fishing"
 if hero.distance_to(VILLAGER)<140: return "talk"
 if hero.distance_to(BED)<174: return "bed"
 if hero.distance_to(SHRINE)<125: return "secret"
 for i in FUNGI.size():
  if hero.distance_to(FUNGI[i])<110 and i not in garden.picked: return str(i)
 if night() and not garden.firefly and hero.distance_to(firefly())<138: return "light"
 return ""

func prompt(hero)->String:
 match _nearest(hero):
  "haus0": return HOUSE_NAMES[0]+" betreten"
  "haus1": return HOUSE_NAMES[1]+" betreten"
  "home": return "Restaurant betreten"
  "left","right": return _plant_prompt(0 if hero.x<PATCH.x else 1)
  "fishing":
   if garden.catch_count >= 3: return "Die Fische schlafen bis morgen"
   if fishing<0: return "Angel auswerfen"
   if fishing<BITE: return "Warte auf den Biss …    ·    Esc abbrechen"
   return "E im grünen Bereich drücken    ·    Esc abbrechen"
  "talk": return "Mit "+["Finn","Ida","Otto"][int(state.day-1)%3]+" sprechen"
  "bed":
   if garden.harvest>=3: return "Das Beet ruht bis morgen"
   if garden.get("crop","")=="": return CROPS[state.season]+" säen"
   if garden.growth>=1: return garden.crop+" ernten"
   if not garden.watered: return "Beet gießen"
   return "Wächst · %d %%"%int(garden.growth*100)
  "secret": return "Waldgeheimnis erkunden"
  "light": return "Glühwürmchen einfangen"
  "": return ""
  _: return "Leuchtpilz sammeln" if luminous() else "Steinpilz sammeln"

func reward(p:Vector2,ingredients:int,money:int,txt:String):
 spark_pos=p
 splash=1
 state.pantry+=ingredients
 state.coins+=money
 effect.emit("pick")
 message.emit(txt)

func interact(hero:Vector2)->bool:
 var place=_nearest(hero)
 match place:
  "haus0","haus1":
   fishing=-1
   visit.emit(0 if place=="haus0" else 1)
  "home":
   fishing=-1
   enter.emit()
  "talk":
   var who=int(state.day-1)%3
   if garden.greeted: message.emit(SECRET[who])
   else:
    garden.greeted=true
    message.emit(GREET[who])
    effect.emit("pick")
  "fishing": _cast()
  "left","right": _tend(0 if place=="left" else 1)
  "bed":
   if garden.harvest>=3: message.emit("Heute ist das Beet abgeerntet.")
   elif garden.get("crop","")=="":
    garden.crop=CROPS[state.season]
    garden.watered=wet()
    garden.growth=0.0
    effect.emit("pick")
    message.emit(garden.crop+" gesät. "+("Der Regen gießt sie." if wet() else "Jetzt gießen!"))
   elif garden.growth>=1:
    reward(BED,2,0,garden.crop+" geerntet!  +2 Zutaten")
    garden.harvest+=1
    garden.crop=""
   elif not garden.watered:
    garden.watered=true
    effect.emit("water")
    message.emit("Gegossen! Bald kannst du ernten.")
   else: message.emit("Die Pflanzen brauchen noch etwas Zeit.")
  "light":
   garden.firefly=true
   reward(firefly(),0,1,"Glühwürmchen gefangen und freigelassen!  +1 Münze")
  "secret":
   if garden.moonlit: message.emit("Die Waldquelle schläft.")
   elif state.moon and night():
    garden.moonlit=true
    reward(SHRINE,2,3,"Mondtau entdeckt!  +2 Zutaten, +3 Münzen")
   else: message.emit("Die Waldquelle erwacht nur im Vollmondlicht.")
  "": return false
  _:
   var i=int(place)
   garden.picked.append(i)
   if luminous(): reward(FUNGI[i],2,0,"Ein Leuchtpilz!  +2 Zutaten")
   else: reward(FUNGI[i],1,0,"Steinpilz gefunden!  +1 Zutat")
 return true

const DOOR=Vector2(828,222)
const VILLAGER=Vector2(1214,383)
const BED=Vector2(1300,810)
const SHRINE=Vector2(283,162)
const PIER=Vector2(306,789)
const FUNGI=[Vector2(326,332),Vector2(146,445),Vector2(438,267)]
const TREE_TRUNKS=[Vector2(1011,858),Vector2(553,772),Vector2(246,608),Vector2(1314,638)]
const GRASS=[
 Vector2(225,151),Vector2(286,170),Vector2(268,208),Vector2(218,247),
 Vector2(304,335),Vector2(400,309),Vector2(489,239),Vector2(557,218),
 Vector2(804,224),Vector2(867,224),Vector2(993,230),Vector2(1054,128),
 Vector2(1096,228),Vector2(1148,321),Vector2(1228,342),Vector2(1290,308),
 Vector2(1321,330),Vector2(1270,400),Vector2(1310,456),Vector2(1470,511),
 Vector2(1462,559),Vector2(1390,656),Vector2(1450,718),Vector2(1430,920),
 Vector2(1360,964),Vector2(1090,967),Vector2(998,897),Vector2(874,909),
 Vector2(800,977),Vector2(754,974),Vector2(685,849),Vector2(429,767),
 Vector2(350,716),Vector2(75,587),Vector2(57,520),Vector2(142,461),
 Vector2(213,430),Vector2(260,346),Vector2(175,281),Vector2(168,237),
 Vector2(221,202),Vector2(189,175)]
const DOCK=[Vector2(238,797),Vector2(375,709),Vector2(412,762),Vector2(295,814)]

func spawn_point()->Vector2:
 return Vector2(828,310)

func valid(p:Vector2)->bool:
 if Rect2(PATCH-Vector2(116,40),Vector2(232,80)).has_point(p): return false
 if Rect2(1241,185,69,169).has_point(p): return true
 if Rect2(1290,316,183,33).has_point(p): return true
 if Rect2(1414,311,63,38).has_point(p): return true
 if Geometry2D.is_point_in_polygon(p,PackedVector2Array(DOCK)): return true
 if Rect2(1127,687,337,240).has_point(p) and not Rect2(1275,878,58,56).has_point(p): return false
 for c in TREE_TRUNKS:
  if p.distance_to(c)<44.0: return false
 return Geometry2D.is_point_in_polygon(p,PackedVector2Array(GRASS))

func _spark(p:Vector2,sz:float,c:Color):
 draw_rect(Rect2((p-Vector2(sz*2,sz*0.5)).round(),Vector2(sz*4,sz)),c)
 draw_rect(Rect2((p-Vector2(sz*0.5,sz*2)).round(),Vector2(sz,sz*4)),c)

func _glow(p:Vector2,radius:float,col:Color):
 for k in 6:
  draw_circle(p,radius*(1.0-k*0.15),Color(col,col.a*0.22))

func _label_at(p:Vector2,txt:String):
 var width=canvas_font.get_string_size(txt,HORIZONTAL_ALIGNMENT_LEFT,-1,22).x
 var box=StyleBoxFlat.new()
 box.set_border_width_all(2)
 box.set_corner_radius_all(10)
 box.bg_color=INK
 box.border_color=GOLD
 draw_style_box(box,Rect2(p.x-width/2-14,p.y-21,width+28,40))
 draw_string(canvas_font,p+Vector2(-width/2,7),txt,HORIZONTAL_ALIGNMENT_LEFT,-1,22,MILK)

func _water():
 for i in 33:
  var p=Vector2(89+fmod(i*86.37,397),0)
  p.y=680+p.x*0.40+fmod(i*77.1,129)
  var pulse=sin(i*4.86+time*2.7)
  p.x+=12*pulse
  draw_rect(Rect2(p.round(),Vector2(19+12*pulse,4)), Color(0.7,1,1,0.28+pulse*0.24))
 for i in 2:
  var q=Vector2(362+sin(time*0.84+i*3.97)*113,882+sin(time*1.52+i*3.87)*23)
  draw_set_transform(q,0,Vector2(1,0.35))
  draw_circle(Vector2.ZERO,14,Color("09497395"))
  draw_set_transform(Vector2.ZERO)
 if fishing<0: return
 var bite=fishing>=BITE
 var target=Vector2(183,832)
 var lure=target+Vector2(0,-absf(sin(time*6))*(22 if bite else 4))
 var origin=hero_pos+Vector2(-10,-31)
 var rod=origin+Vector2(-53,-61)
 draw_line(origin,rod,INK,9)
 draw_line(origin,rod,Color("dfa455"),4)
 draw_line(rod,lure,MILK,2)
 draw_set_transform(target,0,Vector2(1,0.36))
 for i in 2:
  var u=fmod(time+i*0.5,1.0)
  draw_arc(Vector2.ZERO,11+30*u,0,TAU,30,Color(1,1,1,1-u),3)
 draw_set_transform(Vector2.ZERO)
 draw_circle(lure,10,INK)
 draw_circle(lure,7,Color("ff6232"))
 draw_rect(Rect2(lure.x-7,lure.y,14,4),MILK)
 if bite: _label_at(lure-Vector2(0,40),"!")

func _weather():
 if wet():
  draw_rect(Rect2(0,0,1536,1024),Color("3542703d"))
  for i in 136:
   var y=fmod(8723.23*i+time*(762+i%9*27),1050)
   var p=Vector2(fmod(i*831.74+1550-y*0.18,1576),y)
   draw_line(p,p+Vector2(-4,19),Color("bbe6f378"),2)
  if state.weather=="Gewitter":
   var u=fmod(time,15.0)
   if u>8 and u<8.75: draw_rect(Rect2(0,0,1536,1024),Color(0.93,0.87,1.0,0.19*sin((u-8)*PI/0.75)))
 else:
  var snow=state.weather=="Schnee"
  var autumn=state.season=="Herbst"
  var col=Color.WHITE if snow else (Color("e27b36") if autumn else Color("ffcbbc") if state.season=="Frühling" else MILK)
  for i in (84 if snow else 23):
   var p=Vector2(fmod(111.35*i+time*39+sin(i+time)*22,1540),fmod(184.4*i+time*(39+i%9*5),1024))
   draw_rect(Rect2(p.round(),Vector2(6 if autumn else 4,4)),Color(col,0.68))

func _butterflies():
 for i in 4:
  var p=Vector2(348+i*266+cos(time*0.55+i*3.82)*120,500+sin(time*0.83+i*1.87)*86+cos(time*4+i)*12)
  var width=round(4+3*sin(time*17+i))
  for d in [-1,1]:
   var col=[Color("ffbb55"),Color("ff98c2"),Color("bcf5fe"),Color("fffbe4")][i]
   var center=(p+Vector2(d*width,-4)).round()
   draw_rect(Rect2(center-Vector2(width,5),Vector2(width*2,10)),INK)
   draw_rect(Rect2(center-Vector2(width-1,4),Vector2(width*2-2,7)),col)
   draw_rect(Rect2(center-Vector2(width*0.5,-5),Vector2(width,5)),col)
  draw_rect(Rect2(p.round()-Vector2(1,5),Vector2(3,10)),INK)

func _draw():
 if state.is_empty(): return
 for i in FUNGI.size():
  if i not in garden.picked:
   var p=FUNGI[i]
   draw_texture_rect(MUSHROOM,Rect2(p.x-18,p.y-29,36,36),false)
 if garden.get("crop","")!="":
  var img={"Kräuter":LEAVES,"Winterkohl":LEAVES,"Tomaten":TOMATO,"Kürbisse":PUMPKIN}.get(garden.crop,LEAVES)
  for row in 3:
   var y=761+row*42
   if garden.watered:
    draw_rect(Rect2(1190,y-8,219,24),Color("27152a49"))
   for i in 5:
    var s=21+garden.growth*37
    var x=1213+i*43
    draw_texture_rect(img if garden.growth>0.56 else LEAVES,Rect2(x-s/2,y-s*0.72,s,s),false)
 _patch()
 var who=int(state.day-1)%3
 draw_set_transform(VILLAGER,0,Vector2(1,0.3))
 draw_circle(Vector2.ZERO,19,Color("3a281969"))
 draw_set_transform(Vector2.ZERO)
 draw_set_transform(VILLAGER+Vector2(0,round(sin(time*2))),0,Vector2.ONE*Figuren.OUTDOOR_SCALE)
 draw_texture(Figuren.sprite(["finn","ida","otto"][who],"south"),Vector2(-34,-58))
 draw_set_transform(Vector2.ZERO)
 var dusk=clampf((state.hour-15.0)/3.0,0,1)
 var dark=clampf((state.hour-17.5)/3.0,0,1)
 draw_rect(Rect2(0,0,1536,1024),Color(0.98,0.35,0.1,dusk*(1-dark)*0.20))
 draw_rect(Rect2(0,0,1536,1024),Color(0.08,0.08,0.29,dark*0.56))
 _water()
 _weather()
 if not night() and state.weather=="Klar" and state.season!="Winter": _butterflies()
 if night():
  for p in [Vector2(306,721),Vector2(804,110),Vector2(1196,136),Vector2(1360,259)]:
   _glow(p,65+sin(time*3+p.x)*7,Color("ffb64f9c"))
  if not garden.firefly:
   _glow(firefly(),48,Color("eff3529e"))
   _spark(firefly(),5,MILK)
  if state.moon and not garden.moonlit:
   _glow(SHRINE,80,Color("bd94ffad"))
   _spark(SHRINE,6,MILK)
 if luminous():
  for i in FUNGI.size():
   if i not in garden.picked:
    var q=FUNGI[i]-Vector2(0,25)
    _glow(q,40+sin(i+time*3)*6,Color("9eff9399"))
    _spark(q,3,MILK)
 if garden.catch_count<3 and fishing<0: _label_at(Vector2(276,696),"Angeln")
 for i in 2:
  var at=[Vector2(1275,126),Vector2(1447,224)][i]
  _label_at(at+Vector2(0,3*sin(time*2+i)),["Rosa","Benno"][i])
  _glow(STEPS[i]-Vector2(0,18),36,Color("ffd060aa"))
 if not garden.greeted: _label_at(VILLAGER-Vector2(0,96),["Finn","Ida","Otto"][who])
 if garden.harvest<3: _label_at(Vector2(1300,655),"Garten" if garden.get("crop","")=="" else garden.crop)
 if not garden.moonlit: _spark(SHRINE+Vector2(0,-14),4+sin(time*3),MILK)
 if splash>0.0:
  for i in 11:
   var vec=Vector2.RIGHT.rotated(TAU*i/11)
   _spark(spark_pos+vec*(1-splash)*74-Vector2(0,45),4*splash,MILK)


 if fishing>=BITE: _meter()


