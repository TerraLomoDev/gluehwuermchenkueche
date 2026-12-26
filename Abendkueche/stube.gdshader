shader_type canvas_item;
uniform float u_hour=15.0;
uniform float u_floor=0.0;
uniform float u_paper=0.0;
uniform float u_moon=0.0;
uniform bool wet=false;
float blob(vec2 p,vec2 c, vec2 r){
 return 1.0-smoothstep(0.65,1.0,length((p-c)/r));
}
void fragment(){
 vec2 p=UV*vec2(1536.,1024.);
 float daylight=1.-smoothstep(16.,21.,u_hour);
 float sunset=1.-smoothstep(0.,2.8,abs(u_hour-18.5));
 float wind=sin(TIME*1.6)+0.4*sin(TIME*3.1);
 vec2 q=p;
 float leaf=blob(p,vec2(233,175),vec2(57,95))+blob(p,vec2(1343,237),vec2(65,110))+blob(p,vec2(174,544),vec2(45,34))+blob(p,vec2(1368,554),vec2(45,38));
 q.x+=round(wind*leaf*3.6);
 if(p.y<191. && p.x>430. && p.x<1100.){
  float weight=smoothstep(64.,155.,p.y)*(1.-smoothstep(165.,191.,p.y));
  q.x+=round(sin(TIME*1.36+p.x*0.002)*weight*5.);
 }
 vec3 rgb=texture(TEXTURE,q/vec2(1536.,1024.)).rgb;
 float l=dot(rgb,vec3(.3,.6,.1));
 if(p.y>443. && p.y<845. && p.x>107. && p.x<1430. && (p.x>305. && p.x<1235. || p.y<514. || p.y>735.)){
  if(u_floor>1.5) rgb=mix(rgb,vec3(0.68,1.05,1.0)*l,0.8);
  else if(u_floor>0.5) rgb=mix(rgb,vec3(1.38,0.93,0.59)*l,0.86);
 }
 if(u_paper>0. && p.y<431. && p.x>110. && p.x<1420. && rgb.b>rgb.g*0.95 && rgb.r>rgb.b*1.1){
  rgb=mix(rgb,l*(u_paper>1.5?vec3(.72,1.14,.91):vec3(1.1,.83,1.44)),.8);
 }
 if(p.x>661. && p.x<870. && p.y>198. && p.y<311.){
  float sky=clamp((311.-p.y)/112.,0.,1.);
  vec3 day=mix(vec3(.21,.45,.58),vec3(.64,.83,1.),sky);
  day=mix(day,vec3(1.,.51,.26),sunset);
  rgb=mix(rgb,day,daylight*(.32+.59*sky));
  if(u_moon>0. && daylight<.45 && distance(p,vec2(813.,225.))<18.)rgb=vec3(1.,.92,.68);
  if(wet)rgb=mix(rgb,vec3(.74,.82,.94),.22*smoothstep(63.,43.,min(p.y-170.,334.-p.y)));
 }
 rgb*=vec3(1.+daylight*.05,1.+daylight*.18,1.+daylight*.14);
 rgb+=blob(p,vec2(770.,470.),vec2(425.,395.))*(daylight*vec3(.10,.09,.055)+sunset*vec3(.19,.07,.012));
 COLOR=vec4(rgb,1.);
}
