extends Node2D
const NAMES=["Teppich","Blumenvase","Topfpflanze","Aquarium","Bücherregal","Gemälde","Vorhang","Beistelltisch","Kücheninsel","Saisonschmuck"]
const COST=[4,3,4,10,7,5,4,7,12,5]
const INK=Color("42192b")
const DARK=Color("733224")
const WOOD=Color("ad4e29")
const OAK=Color("e37c35")
const GOLD=Color("ffc05c")
const LINEN=Color("fff1ba")
const RUBY=Color("bd3346")
const GREEN=Color("477136")
const LEAF=Color("96ab37")
const MOSS=Color("264436")
const BLUE=Color("367787")
const PINK=Color("f57b6d")
var d={}
var clock=0.0
var preview=-1

func configure(data:Dictionary):
 d=data
 queue_redraw()

func tick(t:float):
 clock=t
 queue_redraw()

func rect(x,y,w,h,color):
 draw_rect(Rect2(round(x),round(y),w,h),color)

func edge(x,y,w,h,c):
 rect(x-1,y,w+2,h,INK)
 rect(x,y-1,w,h+2,INK)
 rect(x,y,w,h,c)

func flower(x,y,c):
 rect(x-1,y-3,3,7,c)
 rect(x-3,y-1,7,3,c)
 rect(x-1,y-1,3,3,GOLD)
 rect(x,y,1,1,OAK)

func _draw():
 if not d.has("decor"): return
 for id in 10:
  if not d.decor.has(id) and preview!=id: continue
  var p=get_local_mouse_position().snapped(Vector2(8,8)) if preview==id else d.decor[id]
  if not p is Vector2: continue
  draw_set_transform(p.round(),0,Vector2.ONE*4)
  if id in [1,2,3,4,7,8]:
   var w=[0,10,12,19,17,0,0,18,22][id]
   rect(-w,11,2*w,4,Color("31131b54"))
  match id:
   0: rug()
   1: vase()
   2: fern()
   3: tank()
   4: books()
   5: painting()
   6: curtains()
   7: table(false)
   8: table(true)
   9: wreath()
 draw_set_transform(Vector2.ZERO)

func rug():
 for x in range(-23,24,2):
  rect(x,-13,1,26,GOLD)
 edge(-24,-11,48,22,RUBY)
 rect(-23,-10,46,20,GOLD)
 rect(-22,-9,44,18,Color("853045"))
 for i in range(-20,21,5):
  for j in [-7,7]:
   rect(i-1,j,3,1,GOLD)
   rect(i,j-1,1,3,GOLD)
 for k in [-12,0,12]:
  for j in range(-5,6):
   var size=5-abs(j)
   rect(k-size,j,size*2+1,1,LINEN if not k else PINK)
  rect(k-1,-1,3,3,RUBY)

func vase():
 for i in 5:
  var n=(i-2)*4
  var x=n+round(sin(clock*1.6+i)*0.7)
  var y=-13+abs(i-2)*3
  rect(x,y,1,10,GREEN)
  rect(min(0,x),y+9,abs(x)+1,2,LEAF)
  flower(x,y,LINEN if i%2==0 else PINK)
 edge(-4,-2,8,7,BLUE)
 edge(-7,3,14,9,BLUE)
 rect(-5,12,10,1,INK)
 rect(-5,3,8,7,Color("65b9ac"))
 rect(-7,6,14,2,LINEN)
 rect(-4,4,3,2,Color.WHITE)
 rect(-4,-2,8,1,LINEN)

func fern():
 for i in 7:
  var u=i-3
  var y=-15+abs(u)*3
  var x=u*3+sin(clock*1.3+i)*1.3
  for j in 13:
   var p=j/12.0
   var w=round(sin(PI*p)*3)+1
   var px=x*p
   var py=4+p*(y-4)-abs(u)*sin(PI*p)*2
   rect(px-w-1,py,2*w+2,3,MOSS)
   rect(px-w,py,2*w,2,LEAF if i%2 else GREEN)
   rect(px,py,1,2,Color("c4d34c"))
 edge(-7,3,14,10,WOOD)
 rect(-6,5,10,7,OAK)
 edge(-8,1,16,4,OAK)
 rect(-7,1,14,1,GOLD)
 for i in [-4,0,4]: rect(i,8,2,2,LINEN)

func tank():
 edge(-18,-11,36,23,Color("18455b"))
 rect(-16,-9,32,18,BLUE)
 rect(-16,-9,32,4,Color("5ebdba"))
 rect(-16,-9,32,1,Color("b2efe1"))
 rect(-16,7,32,3,Color("d89b58"))
 for j in [-13,-9,9,13]:
  for i in 9:
   rect(j+sin(i*0.56+clock)*1.5,7-i,2,2,GREEN if i<4 else LEAF)
 for i in 3:
  var ang=clock*(0.66+i*0.13)+i*2.7
  var x=sin(ang)*10
  var y=-5+4*i+sin(ang*3)*1.5
  var facing=1 if cos(ang)>0 else -1
  var color=[GOLD,PINK,LINEN][i]
  rect(x-facing*4-1,y-2,2,5,color)
  rect(x-2,y-1,5,3,color)
  rect(x+facing,y,1,1,INK)
  var b=fmod(clock*6+i*5,15)
  rect(-7+i*6+sin(b*0.6),6-b,1,1,Color("d5ffff"))
 rect(-15,-8,2,12,Color("d5ffff44"))
 rect(-12,-7,1,5,Color("d5ffff44"))
 edge(-19,10,38,3,WOOD)
 edge(-19,-13,38,3,WOOD)
 rect(-18,-13,36,1,OAK)

func books():
 edge(-15,-15,30,29,WOOD)
 rect(-13,-14,26,26,DARK)
 for r in 3:
  var bottom=-6+r*9
  for j in 8:
   var h=4+(j*7+r)%4
   var x=-12+j*3
   rect(x,bottom-h,3,h,INK)
   rect(x,bottom-h,2,h,[GOLD,RUBY,BLUE,LEAF,PINK][(j+2*r)%5])
   rect(x,bottom-h+1,2,1,LINEN)
  rect(-14,bottom,28,2,OAK)
 edge(-16,-17,32,2,OAK)
 edge(-16,12,32,2,OAK)
 rect(-15,-17,30,1,GOLD)

func painting():
 edge(-17,-12,34,24,WOOD)
 edge(-15,-10,30,20,GOLD)
 edge(-13,-8,26,16,Color("593871"))
 rect(-12,0,24,7,PINK)
 rect(4,-6,5,5,LINEN)
 rect(6,-6,4,3,Color("593871"))
 for x in range(-13,13):
  var y=round(-sin(x*0.23)*3)
  rect(x,y,1,8-y,BLUE)
  var p=round(abs(cos(x*0.38))*4)
  rect(x,p,1,8-p,MOSS)
 for i in [-11,-7,-2,1,10]:
  rect(i,-6+abs(i)%4,1,1,LINEN)

func curtains():
 for s in [-1,1]:
  for i in 30:
   var w=round(11-6*sin(i*0.116)+sin(clock*1.6)*i/22)
   var x=-19 if s==-1 else 19-w
   rect(x-1,i-15,w+2,2,INK)
   rect(x,i-15,w,1,RUBY)
   rect(x+1,i-15,1,1,PINK)
   rect(x+w-2,i-15,1,1,Color("77213b"))
   if i in [14,15,28,29]: rect(x,i-15,w,1,GOLD)
 edge(-20,-17,40,2,OAK)
 for s in [-1,1]: edge(s*21-1,-18,3,4,GOLD)

func table(island):
 var w=21 if island else 16
 for x in [-w+2,w-5]:
  edge(x,1,4,12,WOOD)
  rect(x,4,1,7,OAK)
 if island:
  edge(-w+1,0,w*2-2,11,WOOD)
  for j in [-18,-6,6]:
   edge(j,4,11,6,OAK)
   rect(j+4,5,3,1,LINEN)
 edge(-w,-10,2*w,13,WOOD)
 rect(-w,-10,2*w,10,OAK)
 for j in [-9,-6,-3]: rect(-w,j,w*2,1,GOLD)
 if island:
  edge(-16,-8,15,6,GOLD)
  rect(-13,-6,9,1,LINEN)
  for j in 2:
   draw_texture_rect(preload("res://tomate.png") if j else preload("res://kraut.png"),Rect2(1+j*8,-14,10,11),false)
 else:
  rect(-6,-10,12,16,LINEN)
  rect(-6,3,12,2,RUBY)
  edge(-3,-8,6,5,BLUE)
  flower(0,-11,PINK)
  flower(4,-10,LINEN)

func wreath():
 var season=d.get("season","Herbst")
 var c={"Frühling":PINK,"Sommer":GOLD,"Herbst":OAK,"Winter":LINEN}.get(season,GOLD)
 for j in 18:
  var a=TAU*j/18.0
  var x=round(cos(a)*11)
  var y=round(sin(a)*11)
  edge(x-3,y-3,6,6,GREEN if j%2 else MOSS)
  rect(x-2,y-3,4,2,LEAF)
 for j in 8:
  var a=TAU*j/8.0
  var x=round(cos(a)*11)
  var y=round(sin(a)*11)
  flower(x,y,c)
  if sin(clock*2+j)>0.5: rect(x-1,y-1,2,2,LINEN)
 for i in [-5,1]: edge(i,10,5,5,RUBY)
 rect(-1,11,3,3,GOLD)
