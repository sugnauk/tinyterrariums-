shader_type spatial;
render_mode unshaded;
global uniform float daylight;
varying vec4 pigment;
void vertex(){
 vec3 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 float light=dot(n,normalize(vec3(-0.48,0.84,0.42)));
 float level=floor(clamp(light*0.65+0.39,0.0,1.0)*4.0+0.2)*0.125+0.66;
 vec3 tint=mix(vec3(0.43,0.55,0.74),vec3(1.04,0.99,0.94),daylight);
 pigment=vec4(COLOR.rgb*(COLOR.a<0.8?vec3(1.2):tint*level),1.);
}
void fragment(){ALBEDO=pigment.rgb;}
