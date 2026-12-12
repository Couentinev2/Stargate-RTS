shader_type spatial;
// Cast concrete expansion joints, utility trenches and worn stencil paint, in metres.
// This is the bunker terrain itself, so there is no decal plane above the soldiers' feet.
uniform sampler2D concrete : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rock : source_color, filter_linear_mipmap, repeat_enable;
varying vec3 local;

void vertex() {
	local = VERTEX;
}

float ink(float dist, float radius) {
	float aa = max(fwidth(dist) * 0.5, 0.003);
	return 1.0 - smoothstep(radius-aa, radius+aa, abs(dist));
}

float block(vec2 st, vec2 size) {
	vec2 d = abs(st) - size;
	return max(d.x,d.y);
}

float inside(float d) {
	float aa = max(fwidth(d) * 0.5, 0.006);
	return 1.0 - smoothstep(-aa,aa,d);
}

void fragment() {
	vec2 p = local.xz;
	vec2 a = abs(p);
	vec2 uv = p * 0.098;
	vec3 paving = texture(concrete,uv).rgb;
	float wear = texture(concrete, uv * 2.83 + 0.7).r;
	vec2 slab = p / 4.0;
	vec2 joints = abs(fract(slab+.5)-.5)*4.0;
	float joints_d = min(joints.x, joints.y);
	float seam = ink(joints_d,.018);
	float salt = fract(sin(dot(floor(slab),vec2(21.71,9.63)))*32741.3);
	vec3 base = paving * vec3(.53,.65,.75) * (0.68 + salt * 0.16);
	base *= 1.0-.48*seam-.14*ink(joints_d,.066);
	base += vec3(.023)*ink(joints_d-.045,.016);
	// Dark, ribbed inset drains beyond the bands of paint.
	float long_run = abs(a.x-9.05);
	float short_run = abs(a.y-5.36);
	float drain = min(long_run, short_run);
	float slots = long_run < short_run ? p.y : p.x;
	float slats = smoothstep(.28,.76,sin(slots*43.0))*(1.0-smoothstep(.055,.17,fwidth(slots)));
	vec3 trench = vec3(.038,.052,.063) * (.52+wear*.63+slats);
	trench += vec3(.10,.12,.14) * ink(drain-.205,.017);
	base = mix(base,trench,inside(drain-.24));
	float steel = inside(drain-.24);
	// Debarkation lane and two numbered staging bays.
	vec2 bay = vec2(a.x-5.52, p.y+.18);
	float bay_edge = block(bay,vec2(2.67,4.44));
	float corners = step(1.87,abs(bay.x))*step(3.62,abs(bay.y));
	base *= mix(vec3(1.),vec3(.61,.81,.93),inside(bay_edge)*.68);
	float faded = clamp(wear*2.6-.17,.29,.94);
	float stencil = max(ink(bay_edge,.036)*.58,ink(bay_edge,.103)*corners);
	stencil = max(stencil,ink(abs(bay.x)-1.16,.043)*inside(abs(abs(bay.y)-.63)-.32)*.6);
	float lane = ink(a.x-2.19,.057)*inside(abs(p.y-4.5)-10.2);
	float arrows = ink(abs(fract((p.y-a.x*.73+1.15)/3.5)-.5)*3.5,.084);
	arrows *= inside(a.x-.8)*inside(abs(p.y)-5.);
	float zone = block(vec2(p.x,p.y+12.8),vec2(3.48,4.56));
	float stripe = smoothstep(.45,.52,fract((a.x+p.y)*.89));
	base = mix(base,mix(vec3(.018,.022,.024),vec3(.93,.51,.065),stripe),ink(zone,.21)*faded);
	base = mix(base,vec3(.65,.77,.80),stencil*faded);
	// Curved rail laid into the floor of the silo.
	float ring = length(vec2(p.x,p.y+16.));
	float track = abs(ring-7.8);
	base = mix(base,trench,inside(track-.15));
	base = mix(base,vec3(.47,.52,.54),ink(track-.13,.026)*faded);
	float safety = ink(ring-8.22,.052);
	lane = max(max(lane,arrows),safety);
	float corridor = min(block(vec2(a.x-35.5,a.y-3.37),vec2(24.5,.071)),block(vec2(p.y-37.,a.x-3.37),vec2(23.,.071)));
	base = mix(base,vec3(.91,.52,.101),max(lane,inside(corridor))*faded*.91);
	// Stencilled inspection markings and cable channels along the perimeter.
	float perimeter = max(a.x,a.y);
	float band = ink(perimeter-22.95,.06)*step(4.6,min(a.x,a.y));
	float service = ink(perimeter-22.66,.025)*step(4.6,min(a.x,a.y));
	base = mix(base,vec3(.80,.70,.52),max(band,service)*faded);
	vec3 nm = texture(relief,uv).xyz * 2.0 - 1.0;
	vec3 vnormal = normalize(NORMAL + (VIEW_MATRIX*vec4(nm.x,0.,-nm.y,0.)).xyz*.51);
	float cliff = smoothstep(.25,2.2,local.y);
	ALBEDO = mix(base,texture(rock,p*.092).rgb * vec3(.36,.4,.44),cliff);
	NORMAL = vnormal;
	ROUGHNESS = mix(.70+wear*.17,.48,steel);
	METALLIC = steel*.44;
	SPECULAR = .39;
}
