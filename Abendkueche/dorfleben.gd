extends Node2D
const Figuren=preload("res://figuren.gd")
signal message(txt:String)
signal bell
signal served(name:String,coins:int)

const NAMES=["Otto","Ida","Finn","Luna","Bruno","Maja"]
const DISHES=["Fischsuppe","Apfelkuchen","Pilzsuppe","Mondtee","Kürbiseintopf","Honigmilch"]
const GUESTS=["otto","ida","finn","luna","bruno","maja"]
const TALKS=[
 ["Kalter Fang heute.", "Die Barsche beißen wieder!", "Du solltest mal mit aufs Boot."],
 ["Wie im alten Obstgarten!", "Die Enkel fragen nach dir.", "Ich bringe dir bald Stecklinge."],
 ["Der Wald riecht nach Moos.", "Im Farn schläft ein Rehkitz.", "Morgen zeig ich dir den Pfad."],
 ["Hörst du den Mond singen?", "Ein Stern hat von dir erzählt.", "Die Nacht behütet dein Haus."],
 ["Der Holzstapel ist fertig.", "Die alte Eiche trägt ein Nest.", "Ich hab dir eine Eule geschnitzt."],
 ["Die Linden blühen!", "Heute summt der ganze Garten.", "Ich pflanze Rosen für dich."]]
const GIFTS=["Fang","Äpfel","Pilze","Sternkraut","Kürbis","Honig"]
const DOOR=Vector2(768,1180)
enum {INCOMING,WAITING,EATING,LEAVING}
var data:Dictionary
var parties=[]
var textures={}
var time=0.0
var font=SystemFont.new()
var today=-1

func configure(shared:Dictionary):
 data=shared
 font.font_names=["Trebuchet MS","Verdana"]
 font.font_weight=700
 for guest in GUESTS:
  for facing in ["east","west","south","north"]:
   textures[guest+facing]=Figuren.sprite(guest,facing)
 _day()

func _day():
 today=data.day
 parties.clear()
 time=0
 if data.get("visits_day",-1)!=today:
  data.visits=[]
  data.visits_day=today
 var batch=[3,4,5] if data.moon else [0,1,2]
 var restored=data.order if data.order>=0 else data.meal
 if restored>=0:
  batch.erase(restored)
  batch.push_front(restored)
 var slots=[1,-1,1]
 for id in batch:
  if id in data.visits: continue
  if parties.size()>=3-data.served: break
  var i=parties.size()
  var s=slots[i]
  var seated=restored==id
  parties.append({"id":id,"pos":Vector2(768+s*501,675) if seated else DOOR,
   "side":s,"state":WAITING if seated else INCOMING,"delay":1.65*i,"seat":Vector2(768+s*501,675),
   "face":("west" if s==1 else "east") if seated else "north","walk":0.0,"age":0.0})
 greeting=0
 pup=HOME
 seat_extra()

func seat_extra():
 if not data.decor.has(7): return
 var table=data.decor[7]
 for g in parties:
  if g.id%3!=2: continue
  g.side=1 if table.x>=768 else -1
  g.seat=table+Vector2(-86*g.side,45)
  if g.state==WAITING: g.pos=g.seat

func tick(dt,hero:Vector2):
 if today!=data.day: _day()
 time+=dt
 for g in parties.duplicate():
  if g.delay>0:
   g.delay-=dt
   continue
  if g.state==INCOMING and g.pos==DOOR:
   if parties.any(func(a): return a.seat==g.seat and parties.find(a)<parties.find(g)): continue
   greeting=4.4
   bell.emit()
  g.age+=dt
  if g.state==EATING and g.age>3.0:
   g.state=LEAVING
  if g.state not in [INCOMING,LEAVING]: continue
  var dest=g.seat if g.state==INCOMING else DOOR
  var waypoint=Vector2(DOOR.x,g.seat.y)
  if (g.state==INCOMING and g.pos.y>g.seat.y) or (g.state==LEAVING and g.pos.x!=DOOR.x):
   dest=waypoint
  var diff=dest-g.pos
  g.face=("east" if diff.x>0 else "west") if diff.x!=0 else ("north" if diff.y<0 else "south")
  var old=g.pos
  g.pos=g.pos.move_toward(dest,dt*320)
  g.walk+=old.distance_to(g.pos)*0.043
  if g.pos==g.seat and g.state==INCOMING:
   g.state=WAITING
   g.face="west" if g.side==1 else "east"
  elif g.pos==DOOR and g.state==LEAVING:
   parties.erase(g)
 _dog_tick(dt,hero)
 queue_redraw()

func goal()->Vector2:
 for g in parties:
  if g.id in [data.order,data.meal]: return g.seat
 for g in parties:
  if g.state==WAITING: return g.seat
 for g in parties:
  if g.state==INCOMING: return g.seat
 return Vector2.ZERO

func _close(hero):
 for g in parties:
  if g.state==WAITING and hero.distance_to(g.seat)<183: return g
 return null

func prompt(hero)->String:
 var g=_close(hero)
 if g!=null:
  var n=NAMES[g.id]
  if g.id==data.meal: return "E    Für "+n+" servieren"
  if data.order<0 and data.meal<0: return "E    "+n+" begrüßen"
  if g.id==data.order: return "E    Bestellung erfragen"
  return "E    Mit "+n+" reden"
 if hero.distance_to(pup)<123: return "E    Milo streicheln     F    Füttern"
 return ""

func interact(hero:Vector2)->bool:
 var g=_close(hero)
 if g==null:
  if hero.distance_to(pup)>=123: return false
  attention=14
  delight=1.6
  if data.get("pup_day",-1)!=today:
   data.pup_day=today
   data.coins+=1
   message.emit("Milo findet eine Münze!  +1")
  else: message.emit("Milo folgt dir auf Schritt und Tritt.")
  return true
 var id=g.id
 var n=NAMES[id]
 var bond=int(data.hearts.get(n,0))
 if data.meal==id:
  g.state=EATING
  g.face="east" if g.side==1 else "west"
  g.age=0.0
  data.served+=1
  data.visits.append(id)
  data.meal=-1
  data.order=-1
  data.hearts[n]=mini(5,bond+1)
  var tip=4+mini(bond,3)
  data.coins+=tip
  var gift=""
  if bond>=1:
   gift="   +1 "+GIFTS[id]
   data.pantry+=1
  served.emit(n,tip)
  message.emit("%s  ♥ %d/5    +%d Münzen%s"%[n,data.hearts[n],tip,gift])
 elif data.order<0 and data.meal<0:
  data.order=id
  message.emit(n+" · "+TALKS[id][mini(2,bond)]+"  "+DISHES[id]+", bitte!")
 elif data.order==id: message.emit(n+" · Ich freue mich auf "+DISHES[id]+".")
 else: message.emit(n+" · "+TALKS[id][mini(2,bond)]+" Ich warte gern.")
 return true

func feed(hero)->bool:
 if hero.distance_to(pup)>=143: return false
 if data.pantry<1:
  message.emit("Sammle zuerst etwas Futter im Garten.")
  return true
 if data.get("fed",-1)==today:
  message.emit("Milo ist schon satt.")
  return true
 data.pantry-=1
 data.fed=today
 data.hearts.Milo=mini(5,data.hearts.get("Milo",0)+1)
 feeding=2.2
 delight=3.1
 attention=18
 message.emit("Milo schmatzt zufrieden.   ♥ %d/5"%data.hearts.Milo)
 return true

const HOME=Vector2(1281,929)
const INK=Color("421929")
const CREAM=Color("fff1bf")
const HONEY=Color("ffba50")
const COAT=Color("d76523")
const NOSE=Color("30131d")
const RED=Color("df4140")
var pup=HOME
var pup_goal=HOME
var puppy_t=0.0
var attention=0.0
var delight=0.0
var puppy_step=0.0
var pup_right=false
var greeting=0.0
var feeding=0.0
var snooze=true
var puppy_walk=false

func _dog_tick(dt,player):
 puppy_t+=dt
 attention=maxf(0,attention-dt)
 delight=maxf(0,delight-dt)
 greeting=maxf(0,greeting-dt)
 feeding=maxf(0,feeding-dt)
 if delight>0:
  pup_goal=pup
 elif greeting>0:
  pup_goal=Vector2(861,818)
 elif attention>0:
  if player.distance_to(pup)>119:
   pup_goal=(player+(pup-player).normalized()*89).clamp(Vector2(369,503),Vector2(1145,823))
  else: pup_goal=pup
 elif fmod(puppy_t,38.0)<8.0 and puppy_t>9:
  pup_goal=Vector2(414,515)
 else: pup_goal=HOME
 var dest=pup_goal
 if pup.x>1150 and dest.x<1150:
  dest=Vector2(1130,814)
 elif dest==HOME and pup.x<1110:
  dest=Vector2(1111,814)
 var old=pup
 pup=pup.move_toward(dest,dt*(275 if greeting>0 else 207))
 if abs(pup.x-old.x)>0.1: pup_right=pup.x>old.x
 puppy_walk=old!=pup
 puppy_step+=old.distance_to(pup)*0.093
 snooze=not puppy_walk and delight<=0 and (pup==HOME or pup==Vector2(414,515))
 if snooze: pup_right=false

func _block(x,y,w,h,c):
 draw_rect(Rect2(x,y,w,h),c)

func _trim(x,y,w,h,c):
 _block(x+1,y-1,w-2,h+2,INK)
 _block(x-1,y+1,w+2,h-2,INK)
 _block(x,y,w,h,c)

func _bed():
 var palettes=[[Color("853e62"),Color("c36477")],[Color("477866"),Color("99ac69")],[Color("ba5229"),Color("ffac42")]]
 var pal=palettes[data.basket%3]
 draw_set_transform(HOME,0,Vector2(5,5))
 _trim(-16,-13,32,14,pal[0])
 _block(-15,-12,30,3,pal[1])
 _block(-18,-10,36,9,INK)
 _block(-17,-10,34,8,pal[0])
 _block(-14,-10,28,8,Color("662e46"))
 _trim(-16,-4,32,6,pal[1])
 for i in range(-14,15,4):
  _block(i,-3,2,2,CREAM)
  _block(i+2,0,2,1,pal[0])
 draw_set_transform(Vector2.ZERO)

func _heart(p,s):
 draw_set_transform(p.round(),0,Vector2.ONE*s)
 _block(-3,-2,6,2,RED)
 _block(-3,-3,2,1,RED)
 _block(1,-3,2,1,RED)
 _block(-2,0,4,1,RED)
 _block(-1,1,2,1,RED)
 _block(-2,-2,1,1,CREAM)
 draw_set_transform(Vector2.ZERO)

func _dog():
 var a=4.0
 var sway=sin(puppy_t*2.7)
 var lift=absf(sin(puppy_step))*6 if puppy_walk else 0.0
 if delight>0 and feeding<=0: lift=absf(sin(delight*7))*12
 draw_set_transform(pup.round(),0,Vector2(1,0.2))
 draw_circle(Vector2.ZERO,52,Color("34172666"))
 var p=pup+Vector2(0,-lift-8 if snooze else -lift)
 draw_set_transform(p.round(),0,Vector2(-a if pup_right else a,a))
 if not snooze:
  var tail=round(sin(puppy_t*(18 if delight>0 else 9))*2)
  _trim(7,-10+tail,5,4,COAT)
  _trim(10,-12+tail,3,3,CREAM)
  for i in 4:
   var shift=round(sin(puppy_step+i*PI)*1.6) if puppy_walk else 0
   var x=[-6,-3,3,6][i]+shift
   _block(x-1,-5,4,5,INK)
   _block(x,-4,2,3,CREAM)
 _trim(-6,-9+(0 if not snooze else 2)+round(sway*0.6),15,7,COAT)
 _block(-5,-5 if snooze else -7,5,5,CREAM)
 _block(2,-6 if snooze else -8,5,1,Color("ffa641"))
 if snooze:
  _trim(3,-4,6,4,COAT)
  _block(2,-2,4,2,CREAM)
 var h=4 if snooze else (2 if feeding>0 else 0)
 var head=p+Vector2((-6 if not pup_right else 6)*a,(-9+h)*a+round(sway*1.9))
 draw_set_transform(head.round(),0,Vector2(-a if pup_right else a,a))
 _trim(-4,-4,10,9,COAT)
 _trim(-4,-7,3,5,COAT)
 _trim(2,-7,3,5,COAT)
 _block(-3,-6,1,3,Color("ff9f72"))
 _block(3,-6,1,3,Color("ff9f72"))
 _block(-4,-3,9,6,COAT)
 _block(-4,-2,2,4,CREAM)
 _trim(-7,1,7,4,CREAM)
 _block(-4,1,6,4,CREAM)
 _block(-7,1,2,2,NOSE)
 if snooze or fmod(puppy_t,4.0)>3.8:
  _block(-3,0,3,1,NOSE)
 else:
  _block(-2,-1,2,3,NOSE)
  _block(-2,-1,1,1,Color.WHITE)
  _block(1,1,2,1,Color("faa071"))
 if not snooze:
  _block(-2,5,8,1,INK)
  _block(-2,4,8,1,RED)
  _block(-2,5,2,2,HONEY)
  if delight>0: _block(-5,5,2,2,Color("ff7483"))
 draw_set_transform(Vector2.ZERO)
 if delight>0:
  _heart(pup-Vector2(0,82+sin(delight*5)*8),4)
 if feeding>0:
  var food=pup+Vector2(55 if pup_right else -55,0)
  draw_texture_rect(preload("res://suppe.png"),Rect2(food-Vector2(25,35),Vector2(50,50)),false)
 elif snooze:
  for i in 2:
   var u=fmod(puppy_t*0.44+i*0.5,1)
   var z=pup+Vector2(-35+sin(u*6)*9,-81-61*u)
   var w=6+u*5
   draw_polyline(PackedVector2Array([z+Vector2(-w,-w),z+Vector2(w,-w),z+Vector2(-w,w),z+Vector2(w,w)]),Color(1,0.94,0.75,sin(u*PI)),3)

func _draw():
 if data.is_empty(): return
 _bed()
 _dog()
 for g in parties:
  if g.pos==DOOR: continue
  var p=g.pos
  var moving=g.state in [INCOMING,LEAVING]
  var bounce=absf(sin(g.walk))*7 if moving else sin(time*2.7+g.id)*1.6
  var sip=pow((1-cos(g.age*TAU/1.5))*0.5,1.8) if g.state==EATING else 0
  draw_set_transform(p.round(),0,Vector2(1,0.22))
  draw_circle(Vector2.ZERO,41,Color("3c172660"))
  var lean=sin(g.walk)*0.037 if moving else sip*0.07*g.side
  draw_set_transform((p-Vector2(0,bounce)).round(),lean,Vector2.ONE*3)
  var tex=textures[GUESTS[g.id]+g.face]
  if moving:
   draw_texture_rect_region(tex,Rect2(-34,-58,68,46),Rect2(0,0,68,46))
   for j in 2:
    var shift=sin(g.walk+j*PI)
    var dx=shift*2.6 if g.face in ["east","west"] else 0
    draw_texture_rect_region(tex,Rect2(-34+34*j+round(dx),-12,34,round(16+shift*2)),Rect2(34*j,46,34,16))
  else: draw_texture(tex,Vector2(-34,-58))
  if g.id>=3: _headwear(g.id)
  draw_set_transform(Vector2.ZERO)
  if g.state==WAITING:
   if g.id==data.order or g.id==data.meal or (data.order==-1 and data.meal==-1):
    var at=p-Vector2(0,202+sin(time*3+g.side)*5)
    draw_circle(at,25,INK)
    draw_circle(at,21,HONEY)
    draw_string(font,at+Vector2(-22,10),"!" if g.id!=data.order else "…",HORIZONTAL_ALIGNMENT_CENTER,44,28,INK)
  elif g.state==EATING:
   var dish=p+Vector2(g.side*77,-65)
   if g.id in [3,5]:
    var cup=dish+Vector2(-g.side*34*sip,-40*sip)
    draw_set_transform(cup.round(),0,Vector2.ONE*4)
    _trim(-7,-3,5,6,HONEY)
    _trim(-4,-5,9,10,CREAM)
    _block(-4,1,9,2,Color("d4964e"))
    _block(-3,-5,7,2,Color("7d408a") if g.id==3 else HONEY)
    draw_set_transform(Vector2.ZERO)
    draw_circle(cup+Vector2(-g.side*20,3),9,Color("ffba78"))
    _heart(p-Vector2(0,194+g.age*10),4)
    continue
   elif g.id==1:
    draw_set_transform(dish.round(),0,Vector2.ONE*4)
    _trim(-8,1,16,4,CREAM)
    _trim(-6,-5,12,7,Color("b46035"))
    _block(-6,-3,12,3,Color("ffaf43"))
    for i in 4:
     _block(i*3-5,-6,2,3,CREAM)
    draw_set_transform(Vector2.ZERO)
   else:
    draw_texture_rect(preload("res://suppe.png"),Rect2(dish-Vector2(36,36),Vector2(72,72)),false)
   var tip=dish.lerp(p+Vector2(19*g.side,-114),sip)
   var hand=p+Vector2(g.side*31,-77-sip*13)
   draw_line(tip,hand,INK,9)
   draw_line(tip,hand,CREAM,5)
   draw_circle(hand,9,Color("ffb473"))
   draw_circle(tip,7,CREAM)
   draw_circle(tip,5,HONEY)
   _heart(p-Vector2(0,194+g.age*10),4)

func _headwear(id):
 var cloth=[Color("794695"),Color("c4492e"),Color("ee6d84")][id-3]
 var trim=[Color("b583cc"),Color("862d27"),Color("f9a36e")][id-3]
 if id==3:
  _trim(-14,-42,28,4,Color("492257"))
  _trim(-8,-48,16,6,cloth)
  _trim(-6,-52,10,5,cloth)
  _trim(-2,-55,8,3,cloth)
  _block(-8,-44,16,2,HONEY)
  _block(3,-46,3,5,CREAM)
 elif id==4:
  _trim(-10,-46,20,7,cloth)
  _trim(-11,-42,22,4,trim)
  _block(-6,-46,9,1,Color("ff8c43"))
 else:
  _trim(-9,-46,11,5,Color("c85b1e"))
  for i in 4:
   var x=-10+i*6
   _block(x,-43,5,3,CREAM)
   _block(x+1,-44,3,5,CREAM)
   _block(x+1,-43,2,2,HONEY)

