extends Node2D
signal prepared(recipe:int)
signal cooked(recipe:int,bonus:int)
signal message(txt:String)
signal effect(kind:String)

const RECIPES=["Fischsuppe","Apfelkuchen","Pilzsuppe","Mondtee","Kürbiseintopf","Honigmilch","Ofenbrot","Heiße Schokolade","Waldsüppchen","Gartensuppe","Kürbisbrot","Apfeltee"]
const ITEMS=["Steinpilz","Tomate","Basilikum","Kürbis","Fisch","Apfel","Mehl","Milch","Honig","Kakao"]
const SETS=[[4,1],[5,6],[0,7],[2,8],[3,1],[7,8],[6,7],[9,7],[0,2],[1,2],[3,6],[5,8]]
const RESULT=[13,12,13,11,13,11,10,11,13,13,10,11]
const INK=Color("421e2a")
const PAPER=Color("ffebbf")
const HONEY=Color("ffc266")
const RED=Color("963d32")
const GREEN=Color("3c6846")
const WOOD=Color("a75b37")
const ingredients=[preload("res://pilz.png"),preload("res://tomate.png"),preload("res://kraut.png"),preload("res://kuerbis.png"),preload("res://suppe.png")]
enum {BOOK, SELECT, PREP, TOSS, STIR, FINISH}
var active=false
var data={}
var chosen=[]
var mode=BOOK
var dish=0
var free_mode=false
var t=0.0
var swing=0.0
var strokes=0
var tips=0
var page=0
var tip=""
var tip_time=0.0
var flight=-1.0
var origin=Vector2.ZERO
var last_id=0
var body=SystemFont.new()
var serif=SystemFont.new()
var clickzones=[]
var mouse=Vector2.ZERO

func configure(shared:Dictionary):
 data=shared
 body.font_names=["Trebuchet MS","Verdana"]
 serif.font_names=["Georgia","Cambria"]
 body.font_weight=700
 serif.font_weight=700
 z_index=50
 queue_redraw()

func recipe_name(id)->String:
 return RECIPES[id] if id>=0 and id<12 else "Küchenversuch"

func draw_food(id,p:Vector2,size:float):
 if id>=0 and id<12: art(RESULT[id],p,size,get_parent())

func begin(which,id):
 mode=which
 dish=id
 active=true
 chosen=[]
 free_mode=id<0
 strokes=0
 swing=0
 flight=-1
 tips=0
 t=0
 tip_time=0
 clickzones.clear()
 queue_redraw()

func open_book():
 begin(BOOK,page)

func open_pantry(recipe:int):
 begin(SELECT,recipe)

func open_stove(recipe:int):
 begin(TOSS,recipe)
 chosen=SETS[dish].duplicate()

func close():
 active=false
 clickzones.clear()
 queue_redraw()

func _process(dt):
 if not active: return
 t+=dt
 tip_time-=dt
 swing=maxf(0,swing-dt)
 if flight>=0:
  flight-=dt
  if flight<0: flight=-1
 queue_redraw()

func report(text):
 tip=text
 tip_time=2.3

func step_page(n):
 page=posmod(page+n,12)
 dish=page
 effect.emit("pick")

func handle(e:InputEvent):
 if not active: return
 if e is InputEventMouseButton and e.pressed and e.button_index==1:
  var p=get_local_mouse_position()
  for zone in clickzones:
   if zone[0].has_point(p):
    action(zone[1])
    return
 elif e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE,KEY_B: close()
   KEY_E,KEY_SPACE,KEY_ENTER: action(-1)
   KEY_A,KEY_LEFT: action(-2)
   KEY_D,KEY_RIGHT: action(-3)
   KEY_BACKSPACE: action(-4)
   KEY_0: action(9)
   KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9: action(e.keycode-KEY_1)

func action(id):
 if not active: return
 if id==-5:
  close()
  return
 if mode==BOOK:
  if id==-2: step_page(-1)
  elif id==-3 or id==-1: step_page(1)
  elif id>=0 and id<12: step_page(id-page)
  return
 if mode==SELECT:
  if id==-4:
   chosen.clear()
   tip_time=0
   flight=-1
   return
  if id<0 or id>9: return
  tip_time=0
  if id in chosen:
   chosen.erase(id)
   flight=-1
   return
  if not free_mode and id not in SETS[dish]:
   report("Das passt heute nicht zum Rezept.")
   return
  chosen.append(id)
  origin=cell(id)
  last_id=id
  flight=0.45
  effect.emit("pick")
  if chosen.size()==2:
   if free_mode:
    for k in SETS.size():
     if chosen[0] in SETS[k] and chosen[1] in SETS[k]:
      dish=k
      break
    if dish<0:
     report("Keine Kombination. Versuch es noch einmal!")
     chosen.clear()
     flight=-1
     return
   mode=PREP
   t=0
  return
 if id!=-1: return
 swing=0.31
 match mode:
  PREP:
   strokes+=1
   effect.emit("chop")
   if strokes>=3:
    close()
    prepared.emit(dish)
  TOSS:
   mode=STIR
   t=0
   effect.emit("pick")
  STIR:
   if absf(sin(t*2.7))<=0.35: tips+=1
   effect.emit("stir")
   strokes+=1
   if strokes==3:
    mode=FINISH
    t=0
  FINISH:
   close()
   if dish not in data.unlocked:
    data.unlocked.append(dish)
    message.emit("Neues Rezept im Buch: "+RECIPES[dish])
   if data.get("pantry",0)>0:
    data.pantry-=1
    tips+=1
   effect.emit("done")
   cooked.emit(dish,tips)

func cell(i):
 return Vector2(791+(i%5)*117,422+floori(i/5.0)*169)

func panel(rect,c,b=INK):
 draw_rect(rect,b)
 draw_rect(rect.grow(-4),c)

func txt(s,x,y,size=26,c=INK,f=body):
 var width=f.get_string_size(s,0,-1,size).x
 draw_string(f,Vector2(round(x-width/2),y),s,0,-1,size,c)

func button(rect,s,id,color=RED,sz=23):
 var hot=rect.has_point(mouse)
 panel(rect,color.lightened(0.13) if hot else color)
 txt(s,rect.get_center().x,rect.get_center().y+sz*0.32,sz,PAPER)
 clickzones.append([rect,id])

func _draw():
 if not active: return
 mouse=get_local_mouse_position()
 clickzones.clear()
 draw_rect(Rect2(0,0,1536,1024),Color("1f0a21ab"))
 panel(Rect2(115,116,1306,810),WOOD)
 panel(Rect2(135,134,1266,770),HONEY)
 panel(Rect2(147,146,555,744),PAPER,WOOD)
 panel(Rect2(712,146,677,744),PAPER,WOOD)
 for y in [222,391,648,818]:
  panel(Rect2(677,y,60,21),HONEY)
 button(Rect2(1315,164,54,49),"×",-5,INK,30)
 if mode==BOOK:
  book()
 else:
  recipe()
  kitchen()
 txt("Esc    Schließen",768,967,24,PAPER)

func book():
 txt("Lenis Rezeptbuch",420,225,42,RED,serif)
 txt("%d von 12 entdeckt"%data.unlocked.size(),420,266,25)
 for k in 12:
  var y=296+k*46
  var r=Rect2(174,y,490,43)
  if page==k or r.has_point(mouse): draw_rect(r,HONEY)
  txt("%02d"%(k+1),215,y+30,22,RED)
  txt(RECIPES[k] if k in data.unlocked else "Unbekannt",432,y+30,25)
  clickzones.append([r,k])
 recipe()

func recipe():
 var x=1050 if mode==BOOK else 420
 var known=dish>=0 and (mode!=BOOK or dish in data.unlocked)
 txt("REZEPT  %02d"%(dish+1) if known else "VERSUCHSKÜCHE",x,238,23,RED)
 txt(RECIPES[dish] if known else "Deine Kreation",x,309,41,INK,serif)
 draw_line(Vector2(x-182,346),Vector2(x+182,346),WOOD,3)
 if known:
  art(RESULT[dish],Vector2(x,442+sin(t*2)*4),158)
 else: txt("?",x,487,112,RED,serif)
 txt("ZUTATEN",x,580,22,RED)
 for j in 2:
  var p=Vector2(x-104+j*208,655)
  var id=SETS[dish][j] if dish>=0 else (chosen[j] if j<chosen.size() else -1)
  if id>=0:
   draw_circle(p,54,Color("c4d28e") if id in chosen else Color("f0c992"))
   art(id,p,86)
   txt(ITEMS[id],p.x,752,25)
  else: txt("?",p.x,p.y+18,51,WOOD)
 txt("+",x,671,42,RED)
 if mode==BOOK:
  button(Rect2(772,791,231,65),"A   Zurück",-2)
  button(Rect2(1096,791,230,65),"D   Weiter",-3)
 else:
  txt("Frische Zutat   +1 Trinkgeld" if data.get("pantry",0)>0 else "Alles in deinem Tempo",x,831,24,GREEN)

func oven():
 panel(Rect2(837,321,426,342),WOOD)
 panel(Rect2(862,348,376,291),Color("672436"))
 for i in 7:
  var h=26+round(10*sin(t*9+i))
  draw_rect(Rect2(887+47*i,628-h,38,h),Color("dd622a"))
  draw_rect(Rect2(894+47*i,628-h*0.68,24,h*0.68),HONEY)
 panel(Rect2(871,564,358,25),Color("d9a070"))

func steam():
 for i in 3:
  for j in 10:
   var u=fmod(t*0.77+j/10.0,1.0)
   var pos=Vector2(986+i*64+sin(7*u+t*4+i)*12,418-u*104).round()
   draw_rect(Rect2(pos,Vector2(9,12)),Color(0.7,0.33,0.22,sin(u*PI)*0.46))

func kitchen():
 var x=1050
 if mode==SELECT:
  txt("Vorratskammer",x,253,40,RED,serif)
  txt("Zwei Zutaten wählen",x,310,26)
  for i in 10:
   var p=cell(i)
   var r=Rect2(p-Vector2(56,58),Vector2(112,146))
   panel(r,Color("c4d28e") if i in chosen else (HONEY if r.has_point(mouse) else Color("f4d099")),WOOD)
   art(i,p+Vector2(0,5),75)
   txt(ITEMS[i],p.x,p.y+72,20)
   txt(str((i+1)%10),p.x-36,p.y-32,19,RED)
   clickzones.append([r,i])
  txt(tip if tip_time>0 else "1–9, 0   oder klicken",x,741,23,RED)
  button(Rect2(856,790,384,63),"Rücktaste   Neu wählen",-4)
 else:
  var bread=RESULT[dish] in [10,12]
  var drink=RESULT[dish]==11
  var heading="Anrichten"
  var command="Garnieren"
  var hit=sin(PI*swing/0.31)
  if mode==PREP:
   heading="Vorbereiten"
   command="Portionieren" if drink or dish==6 else "Schneiden"
   panel(Rect2(830,410,440,233),WOOD)
   for i in 4:
    draw_rect(Rect2(840,421+i*54,420,51),Color("e69e51"))
   for i in 2:
    art(chosen[i],Vector2(954+162*i,520),134)
   for i in strokes:
    draw_line(Vector2(926+i*84,470),Vector2(912+i*84,578),INK,6)
   var knife=Vector2(917+strokes*84,339+hit*121)
   panel(Rect2(knife,Vector2(125,57)),Color("d4dde2"))
   panel(Rect2(knife+Vector2(120,0),Vector2(75,31)),RED)
  elif mode==FINISH:
   heading="Frisch aus dem Ofen" if bread else ("Servierbereit" if drink else "Der letzte Schliff")
   command="Aus dem Ofen holen" if bread else ("Einschenken" if drink else "Mit Kräutern garnieren")
   if bread:
    oven()
    art(RESULT[dish],Vector2(x,482),210+50*minf(1,t))
   else:
    steam()
    art(RESULT[dish],Vector2(x,508+sin(t*3)*6),277)
    if not drink: art(2,Vector2(x+72,420+sin(t*3)*10),70)
   txt("Trinkgeld   +%d"%tips,x,708,26,GREEN)
  else:
   heading="Backstube" if bread else ("Teeküche" if drink else "Suppenkessel")
   command="Zutaten dazugeben" if mode==TOSS else ("Teig kneten" if bread else "Umrühren")
   panel(Rect2(887,479,326,96),INK)
   panel(Rect2(911,470,278,145),RED)
   panel(Rect2(889,449,322,59),Color("e59541"))
   draw_rect(Rect2(905,461,290,20),HONEY)
   if mode==STIR:
    var spoon=Vector2(1050+sin(t*4)*100,464+cos(t*4)*12)
    var top=spoon+Vector2(61+sin(t*3)*34,-145+hit*54)
    draw_line(spoon,top,INK,30)
    draw_line(spoon,top,WOOD,20)
    draw_circle(spoon,23,WOOD)
    panel(Rect2(821,650,458,36),WOOD)
    draw_rect(Rect2(972,654,156,28),HONEY)
    draw_rect(Rect2(1043+sin(t*2.7)*222,642,14,52),INK)
    txt("Gold bringt Trinkgeld",1050,728,23,RED)
   for j in 2:
    var u=clampf((t-j*0.17)*1.75,0,1) if mode==STIR else 0.0
    if u<1: art(chosen[j],Vector2(x+(-135+270*j)*(1-u),354+119*u-60*sin(u*PI)),94*(1-u))
  txt(heading,x,254,36,RED,serif)
  if mode==PREP: txt("%d / 3"%strokes,x,722,27,RED)
  if mode in [PREP,STIR]: command+="   %d/3"%[strokes]
  button(Rect2(793,767,514,83),"E    "+command,-1,GREEN,27)
  clickzones.append([Rect2(796,288,512,447),-1])
 if flight>=0:
  var u=1.0-flight/0.45
  var p=origin.lerp(Vector2(420,644),u)
  p.y-=sin(u*PI)*188
  art(last_id,p,94)
# Small hand-pixelled ingredients and finished dishes, drawn in 14 × 14 cells.
const PIX = {
 4:["..............","..............","......###.....","....##aa##..##","..##bbbbb###b#",".#wbwbbaaaabb#","#ww#wwbaaabb#.","#wwwwwwabbaab#",".#wwwwwbb###b#","..###ww##...##",".....##......."],
 5:[".......#..###.","......#r##gg#.","......#r#gg#..","...####r###...","..#pppppppp#..",".#pwwppppppp#.","#pwwppppppppp#","#pwpppppppppr#","#pppppppppprr#","#pppppppppprr#",".#pppppppprr#.","..#rrrprrrr#..","...###.####..."],
 6:["...########...","...#ccwwcc#...","....#cwcc#....","...########...","...#yyooyy#...","..#wwwwwwcc#..",".#wwwwoowwcc#.",".#wwwoyyowcc#.","#wwwooyyowccc#","#cwwwoowwcccc#","#cccccccccccc#",".############."],
 7:["....######....","....#pppr#....","....######....","....#wbbc#....","...#wwbbc#....","..#wwwwwwc#...","..#wccwwwc#...","..#wwwaawc#...","..#wwaaawc#...","..#wwwaawc#...","..#wwwwwcc#...","..#ccccccc#...","...#######...."],
 8:["...########...","...#ooooor#...","...########...","..#wwyyyyo#...",".#wwyyyyyyy#..",".#yyyyyoyyo#..",".#oyoyoooyo#..",".#owwwwwwwo#..",".#owwooowwo#..",".#owwwwwwwo#..",".#rooooooor#..","..#########..."],
 9:["..#########...","..#ooo#ooo#...","..#orr#orr#...","..#########...","..#ooo#ooo#...","..#orr#orr#...","..######ww#...","..#wwwwwcc#...","..#cccpprr#...","..#pppprrr#...","..#pprrrrr#...","..#########..."],
 10:["..............","....######....","..##yccyy###..",".#cyyocyycyy#.","#cyyoccoycyyo#","#yyoccyoyyooo#","#yoyyyoyoooor#","#ooooooooorrr#",".#rrrrrrrrrr#.","..##########.."],
 11:["..............","..########....",".#wwwwwwww#...",".#woooooow###.",".#wwwwwwww#ww#",".#pppppppr#cw#",".#ppwwpppr#ww#",".#ppwwpppr###.","..#pppppr#....","...######.....",".##########..."],
 12:["..............",".....###......","....#ppr#.....","...##rr###....","..#cyyyyyy#...",".#ccyyyyyyy#..","#wwwwwwwwwww#.","#rpprppprppr#.","#yyyyyyyyyyy#.","#ooooooooooo#.",".###########.."]
}
const PAL={"#":Color("451e27"),"a":Color("368c90"),"b":Color("70d3cd"),"w":Color("fff3cf"),"c":Color("e5ba85"),"r":Color("963833"),"o":Color("d87628"),"p":Color("ee5133"),"y":Color("ffb735"),"g":Color("88a734")}
func art(id,p,s,canvas=self):
 if id<4 or id==13:
  canvas.draw_texture_rect(ingredients[4 if id==13 else id],Rect2(p-Vector2.ONE*s/2,Vector2.ONE*s),false)
  return
 var rows=PIX[id]
 var unit=maxi(2,roundi(s/14.0))
 var start=(p-Vector2(7,rows.size()*0.5)*unit).round()
 for y in rows.size():
  for x in rows[y].length():
   var ch=rows[y][x]
   if ch!=".": canvas.draw_rect(Rect2(start+Vector2(x,y)*unit,Vector2.ONE*unit),PAL[ch])
