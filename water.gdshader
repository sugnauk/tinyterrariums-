shader_type spatial;
render_mode unshaded,cull_disabled,depth_draw_never;
global uniform float daylight;
varying vec3 p;
varying vec3 n;
varying vec3 pigment;
void vertex(){p=VERTEX;n=NORMAL;pigment=COLOR.rgb;}
void fragment(){
 vec2 px=floor(p.xz*45.)/45.;
 float ripple=sin(px.x*19.+sin(px.y*8.+TIME*.9)*1.6+TIME*2.7)+sin(px.y*22.-TIME*2.);
 float glint=step(1.62,ripple)*.45+step(1.15,ripple)*.13;
 float edge=step(.91,fract(p.y/.082-.18))*.045;
 vec3 c=pigment*(n.y>.5?1.13:.77);
 c+=vec3(.19,.44,.38)*glint*(n.y>.5?1.:.25);
 ALBEDO=(c+edge)*mix(vec3(.46,.64,.92),vec3(1.),daylight);
 ALPHA=clamp(.57+glint*.28+(n.y>.5?0.:.1),.56,.82);
}
