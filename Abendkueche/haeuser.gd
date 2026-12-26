extends Node2D
const Figuren=preload("res://figuren.gd")
const NAMES=["Rosa","Benno"]
const DOOR=Vector2(768,914)
const STORY=[
 ["Jeden Herbst legte meine Oma Lavendel zwischen ihre Kochbücher.","Wenn ich heute eine Seite umblättere, rieche ich noch ihren Garten."],
 ["Mein erstes Boot war aus einem Stück Kiefer. Es fuhr genau bis","zum anderen Ufer. Da hat Otto es aus dem Schilf gefischt."]]
const CHAT=[
 [["Die Melisse ist wieder da! Reib mal ein Blatt zwischen den Fingern.","Riechst du die Zitrone? Davon kommt ein Zweig in meinen Tee."],
 ["Morgens um fünf ist mein Garten am lautesten.","Die Hummeln streiten sich um die erste Salbeiblüte."],
 ["Ich trockne gerade Apfelschalen. Mit etwas Minze schmecken sie","fast wie der letzte warme Tag am See."],
 ["Ich ziehe Kresse auf der Fensterbank. Jeden Morgen ein bisschen","Grün, auch wenn draußen nur noch Schnee liegt."]],
 [["Heute schnitze ich Nistkästen. Einen hänge ich an deine Küche.","Dann hast du beim Frühstück Gesellschaft."],
 ["Die Kinder lassen kleine Segelboote am Steg zu Wasser.","Wer als Letztes ankommt, darf meines behalten."],
 ["Hörst du, wie der Wind am Fenster rüttelt?","Aus den Ästen vom letzten Sturm mache ich Holzlöffel."],
 ["Für den ersten Schnee habe ich die Kufen frisch gewachst.","Milo fährt am liebsten ganz vorne auf dem Schlitten."]]]
var hero
var index=-1
var npc=Vector2.ZERO
var route=[]
var waypoint=0
var rest=0.0
var clock=0.0
var facing="south"
var textures={}
var reply=[]
var focus=0
var data={}
var moving=false

func setup(parent):
 hero=parent
 data=parent.data
 for n in NAMES:
  for d in ["north","south","west","east"]:
   textures[n+d]=Figuren.sprite(n.to_lower(),d)
 if not data.has("neighbors"): data.neighbors={"errand":0,"met":[0,0],"talks":[0,0]}
 visible=false

func name_of():
 return NAMES[index]

func open(i):
 index=i
 visible=true
 clock=0
 rest=4
 reply=[]
 focus=0
 waypoint=0
 facing="south"
 route=ROUTES[i]
 npc=route[0]
 moving=false
 queue_redraw()

func advance(dt,p):
 clock+=dt
 moving=false
 if p.distance_to(npc)<189:
  var v=p-npc
  facing=("south" if v.y>0 else "north") if abs(v.y)>abs(v.x) else ("east" if v.x>0 else "west")
  rest=2.2
 elif rest>0:
  rest-=dt
  facing="south"
 else:
  var aim=route[(waypoint+1)%route.size()]
  npc=npc.move_toward(aim,dt*79)
  moving=true
  facing="east" if aim.x>npc.x else "west"
  if npc==aim:
   waypoint=(waypoint+1)%route.size()
   rest=4.5
 queue_redraw()

func at_door(p):
 return p.distance_to(DOOR)<116

func prompt(p):
 if at_door(p): return "E    Zurück ins Dorf"
 if p.distance_to(npc)<189: return "E    Mit "+name_of()+" sprechen"
 return "Geh zu "+name_of()+"   ·   Ausgang unten"

func greeting():
 var n=data.neighbors
 if index==0 and n.errand==2: return ["Oh, der neue Löffel! Benno hat sogar eine Blüte hineingeschnitzt.","Hast du ihn für mich mitgebracht?"]
 if index==1 and n.errand==1: return ["Ist das Rosas Tee? Den Duft erkenne ich bis zur Tür!","Ich habe hier auch etwas für sie."]
 if n.talks[index]==0:
  return [["Willkommen! Ich bin Rosa. Häng deinen Mantel einfach dort auf.","Darf ich dir etwas aus meinem Kräutergarten erzählen?"],
   ["Grüß dich, ich bin Benno. Pass auf die Holzspäne auf!","Ich arbeite gerade an einem Geschenk für meine Nachbarin."]][index]
 if data.hour>=19: return ["Schön, dass du so spät noch vorbeischaust, Leni.","Jetzt, wo es still wird, kann ich am besten erzählen."]
 return ["Hallo Leni! Wie schön, dich wiederzusehen.","Hast du Zeit für einen kleinen Plausch?"]

func errand_label():
 var s=data.neighbors.errand
 if s==0: return "Kann ich helfen?" if index==0 else "Was braucht Rosa?"
 if s==1: return "Tee für Benno" if index==0 else "Tee überreichen"
 if s==2: return "Löffel überreichen" if index==0 else "Für Rosa?"
 return "Wie geht es euch?"

func answer(choice):
 if not reply.is_empty():
  reply=[]
  focus=0
  return
 if choice==3:
  hero.modal=""
  return
 var n=data.neighbors
 var who=name_of()
 if n.met[index]!=data.day:
  n.met[index]=data.day
  data.hearts[who]=mini(5,data.hearts.get(who,0)+1)
 n.talks[index]+=1
 match choice:
  0: reply=CHAT[index][hero.SEASONS.find(data.season)]
  1: reply=STORY[index]
  2:
   match n.errand:
    0:
     if index==0:
      n.errand=1
      reply=["Bringst du Benno nebenan diesen Tee? Er vergisst beim Schnitzen","immer die Zeit. Sag ihm, die Minze kommt aus meinem Garten."]
     else: reply=["Rosas Kochlöffel ist mitten beim Rühren zerbrochen.","Geh mal zu ihr ins obere Haus. Ich schnitze derweil einen neuen."]
    1:
     if index==1:
      n.errand=2
      reply=["Danke, Leni! Der Tee kommt genau richtig.","Nimm bitte diesen neuen Kochlöffel mit zu Rosa ins obere Haus."]
     else: reply=["Der Tee bleibt in der Kanne schön heiß.","Bennos Werkstatt ist gleich rechts hinter dem Brunnen."]
    2:
     if index==0:
      n.errand=3
      data.coins+=5
      data.pantry+=2
      reply=["Der ist wunderschön! Danke, dass du uns geholfen hast.","Für deine Küche gebe ich dir 2 frische Zutaten und 5 Münzen."]
     else: reply=["Der Löffel ist aus Kirschholz. Er hält ein Leben lang.","Rosa wohnt oben am Brunnen."]
    _: reply=[["Ich benutze den Löffel jeden Tag. Morgen rühre ich damit","wieder ein Glas Waldbeermarmelade an."],["Rosa hat mir einen ganzen Topf Minze ans Fenster gestellt.","Jetzt kann ich meinen Tee direkt hier ernten."]][index]
 hero.effect("pick")
 hero.save_game()

func handle(e):
 if e is InputEventKey and e.pressed and not e.echo:
  match e.keycode:
   KEY_ESCAPE: hero.modal=""
   KEY_LEFT,KEY_A,KEY_UP,KEY_W: focus=posmod(focus-1,4)
   KEY_RIGHT,KEY_D,KEY_DOWN,KEY_S: focus=(focus+1)%4
   KEY_E,KEY_SPACE,KEY_ENTER: answer(focus)
   KEY_1,KEY_2,KEY_3,KEY_4: answer(e.keycode-KEY_1)
 elif e is InputEventMouseButton and e.pressed and e.button_index==1:
  var p=get_local_mouse_position()
  if not reply.is_empty(): answer(0)
  else:
   for i in 4:
    if choice_rect(i).has_point(p): answer(i)

func choice_rect(i):
 return Rect2(205+(i%2)*572,815+int(i/2)*83,550,70)

func draw_talk():
 var n=name_of()
 var ink=hero.INK
 var paper=hero.PAPER
 hero.box(156,628,1224,374,paper,ink)
 hero.box(198,590,345,68)
 hero.label(n+"    ♥ "+str(data.hearts.get(n,0))+" / 5",370,635,30,paper,hero.title)
 var lines=greeting() if reply.is_empty() else reply
 for i in lines.size(): hero.label(lines[i],768,715+i*48,29,ink)
 if not reply.is_empty():
  hero.box(463,821,610,78)
  hero.label("E   Weiter      ·      Esc   Tschüss",768,871,26)
 else:
  for i in 4:
   var r=choice_rect(i)
   var sel=i==focus
   hero.box(r.position.x,r.position.y,r.size.x,r.size.y,Color("824130") if sel else ink,hero.GOLD if sel else ink)
   hero.label(str(i+1)+"    "+["Was gibt’s Neues?","Erzähl mir von dir.",errand_label(),"Bis bald!"][i],r.get_center().x,r.position.y+45,26)

const ROOMS=[preload("res://kraeuterstube.png"),preload("res://werkstatt.png")]
const ROUTES=[[Vector2(571,609),Vector2(948,609)],[Vector2(953,565),Vector2(485,565)]]
func valid(p):
 if p.distance_to(npc)<67: return false
 if p.y>864: return p.x>670 and p.x<866 and p.y<941
 if index==0:
  if p.y<528 or p.x<200 or p.x>1315: return false
  if p.y<565 and (p.x<410 or p.x>961): return false
  if p.y<624 and (p.x<301 or p.x>1245): return false
  return true
 return Rect2(200,460,1140,407).has_point(p) and (p.y>551 or (p.x>408 and p.x<1220))

func _draw():
 if index<0: return
 draw_texture_rect(ROOMS[index],Rect2(0,0,1536,1024),false)
 var evening=clampf((data.hour-16.0)/4.0,0,1)
 draw_rect(Rect2(0,0,1536,1024),Color(0.13,0.07,0.27,evening*0.29))
 var lamps=[Vector2(171,170),Vector2(768,109),Vector2(1365,169),Vector2(705,362)] if index==0 else [Vector2(244,137),Vector2(451,266),Vector2(1032,171),Vector2(1072,346)]
 for p in lamps:
  for i in 10: draw_circle(p,(102+sin(clock*3+p.x)*12)*(1-i*0.095),Color(1,0.7,0.1,0.025))
 for j in 17:
  var u=fmod(j*0.137+clock*(0.1 if index==0 else 0.53),1)
  var p=Vector2(724+sin(j*3.47+u)*392,685-u*422) if index==0 else Vector2(1068+sin(j*6.7+u*3)*38,347-u*72)
  draw_rect(Rect2(p.round(),Vector2(4,4)),Color(1,0.93,0.52,sin(u*PI)))
 draw_set_transform(npc,0,Vector2(1,0.23))
 draw_circle(Vector2.ZERO,45,Color("3c172660"))
 var bob=absf(sin(clock*10))*6 if moving else sin(clock*2)*2
 draw_set_transform((npc-Vector2(0,bob)).round(),sin(clock*10)*0.035 if moving else 0.0,Vector2.ONE*3)
 draw_texture(textures[name_of()+facing],Vector2(-34,-58))
 draw_set_transform(Vector2.ZERO)
 if hero.modal!="talk":
  var n=npc-Vector2(0,195)
  draw_rect(Rect2(n-Vector2(58,22),Vector2(116,44)),hero.INK)
  draw_string(hero.font,n+Vector2(-58,8),name_of(),HORIZONTAL_ALIGNMENT_CENTER,116,24,hero.PAPER)
