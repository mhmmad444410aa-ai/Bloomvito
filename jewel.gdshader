shader_type canvas_item;
render_mode unshaded;
uniform vec2 dimensions;
uniform vec3 top : source_color;
uniform vec3 base : source_color;
uniform vec3 edge : source_color;
uniform float radius;
uniform float pressed = 0.;
uniform float glow = 0.;
uniform float disabled = 0.;
uniform bool primary=false;
float rounded(vec2 p, vec2 halfsize, float r){
	vec2 d=abs(p)-halfsize+r;
	return min(max(d.x,d.y),0.)+length(max(d,vec2(0.)))-r;
}
void fragment(){
	vec2 halfsize=dimensions*.5;
	vec2 p=(UV-.5)*dimensions;
	float y=UV.y;
	float lift=5.*(1.-pressed);
	vec2 q=p+vec2(0.,lift-2.);
	float d=rounded(q,halfsize-vec2(3.,6.),radius);
	float shadow=rounded(p-vec2(0.,3.),halfsize-vec2(2.,4.),radius);
	float aa=max(fwidth(d)*.65,.24);
	vec3 gold=mix(edge*.48,edge,clamp(1.15-y,0.,1.));
	vec3 fill=mix(top,base,smoothstep(.12,.95,y));
	fill+=.055*(1.-smoothstep(-.15,.18,y-.34+.18*UV.x));
	fill+=.1*exp(-abs(d+5.)*.55);
	fill+=.08*glow-.065*pressed;
	fill=mix(fill,gold,.65*(1.-smoothstep(.2,1.1,abs(d+5.))));
	vec3 col=mix(fill,gold,smoothstep(-2.8-aa,-2.8+aa,d));
	if (primary) {
		vec3 rim=mix(vec3(1.,.62,.14),edge,smoothstep(.03,.93,1.-y));
		rim+=.24*exp(-abs(d+3.)*.8);
		col=mix(col,rim,smoothstep(-6.-aa,-6.+aa,d));
	}
	col=mix(col,vec3(.026,.063,.128),smoothstep(-aa,aa,d));
	col=mix(col,vec3(.07,.14,.22),disabled*.56);
	COLOR*=vec4(col,1.-smoothstep(-aa,aa,shadow));
}
