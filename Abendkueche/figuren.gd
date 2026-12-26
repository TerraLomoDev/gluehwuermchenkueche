extends RefCounted

# A shared 68 px canvas keeps the feet at (34,58) and the legs below row 46.
const OUTDOOR_SCALE=1.35
const INK=Color("412332")
static var cache={}

static func sprite(person:String,direction:String,frame:int=-1)->Texture2D:
 var key=person+direction+str(frame)
 if cache.has(key): return cache[key]
 var base={"luna":"rosa","bruno":"benno","maja":"ida"}.get(person,person)
 var path="rotations/"+direction if frame<0 else "animations/walking/%s/frame_%03d"%[direction,frame]
 var source=load("res://%s/Idle/%s.png"%[base,path]).get_image()
 var bounds=source.get_used_rect()
 var img=Image.create(68,68,false,Image.FORMAT_RGBA8)
 var cut=roundi(bounds.size.y*0.38)
 for part in 2:
  var area=Rect2i(bounds.position,Vector2i(bounds.size.x,cut))
  if part==1:
   area.position.y+=cut
   area.size.y=bounds.size.y-cut
  var piece=source.get_region(area)
  var w=roundi(bounds.size.x*50.0/bounds.size.y*(1.15 if part==0 else 1.0))
  piece.resize(w,21 if part==0 else 29,Image.INTERPOLATE_NEAREST)
  img.blit_rect(piece,Rect2i(Vector2i.ZERO,piece.get_size()),Vector2i(34-int(w/2),8 if part==0 else 29))
 var dye={"luna":Color("9052bc"),"bruno":Color("d6502f"),"maja":Color("ff798e")}.get(person)
 for y in range(8,58):
  for x in range(68):
   var c=img.get_pixel(x,y)
   if c.a<0.5: continue
   if c.v<0.27: c=INK
   elif dye!=null and y>=28 and y<49 and (c.b>c.r or c.r>c.g*1.6):
    c=dye*(0.35+c.v*0.7)
   c=c.lerp(Color("ffbd75"),0.055)
   img.set_pixel(x,y,Color(snappedf(c.r,0.05),snappedf(c.g,0.05),snappedf(c.b,0.05),1))
 cache[key]=ImageTexture.create_from_image(img)
 return cache[key]
