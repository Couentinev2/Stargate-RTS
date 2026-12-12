shader_type spatial;
render_mode cull_back;
// Splat-mapped terrain: 4 PBR layers blended by vertex colour, with two-scale sampling and macro variation to hide tiling.
uniform sampler2D albedo0 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo1 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo2 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D albedo3 : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal0 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal1 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal2 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal3 : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tint0 : source_color = vec4(1.0);
uniform vec4 tint1 : source_color = vec4(1.0);
uniform vec4 tint2 : source_color = vec4(1.0);
uniform vec4 tint3 : source_color = vec4(1.0);
uniform float uvs0 = 0.1;
uniform float uvs1 = 0.1;
uniform float uvs2 = 0.1;
uniform float uvs3 = 0.1;
uniform sampler2D macro_noise : filter_linear_mipmap, repeat_enable;
uniform float rough_base = 0.95;
uniform int landscape_style = 0;
uniform bool near_detail = false;
uniform float breeze = 0.0;
uniform vec2 gate_center;
uniform float sea = -200.0;
uniform vec4 weathered_stone : source_color = vec4(0.45, 0.33, 0.25, 1.0);
uniform vec4 stone_inlay : source_color = vec4(0.63, 0.48, 0.28, 1.0);

varying vec3 lpos;
varying vec3 wnormal;
varying vec4 splat;

void vertex() {
	lpos = VERTEX;
	wnormal = NORMAL;
	splat = COLOR;
}

vec3 layer(sampler2D tex, vec2 p, float s) {
	vec3 a = texture(tex, p * s).rgb;
	vec2 q = vec2(p.x * 0.86 + p.y * 0.5, p.y * 0.86 - p.x * 0.5) * s * 0.23;
	vec3 b = texture(tex, q).rgb;
	return mix(a, b, 0.45) * 1.02;
}

// Covered flagstones remain part of the terrain surface, even when traversed by units.
vec3 gate_paving(vec2 p, float grain, float drift, vec3 ground) {
	vec2 local = p - gate_center;
	float span = landscape_style == 1 ? 9.2 : 7.6;
	if (landscape_style == 7) { span = 6.5; }
	if (landscape_style == 6 || landscape_style == 5) { span = 4.8; }
	float apron = length(vec2(local.x, (local.y - 3.0) * 0.84)) - (span + 3.0);
	float avenue = max(abs(local.x) - span + max(local.y - 18.0, 0.0) * 0.13,
		max(-2.0 - local.y, local.y - (landscape_style == 1 ? 30.0 : 41.0)));
	if (landscape_style == 3 || landscape_style == 4 || landscape_style == 5 || landscape_style == 6) {
		avenue = 1000.0;
	}
	float outline = min(apron, avenue);
	if (landscape_style == 7) {
		outline = length(local - vec2(0.,3.0)) - 12.;
	}
	if (landscape_style == 8) {
		outline = min(apron, max(abs(local.x) - 7.1, abs(local.y) - 36.));
	}
	float exposed = 1.0 - smoothstep(-1.5, 1.7, outline + (grain - 0.5) * 4.2);
	if (exposed < 0.001) {
		return ground;
	}
	vec2 tiles = local / (landscape_style == 7 ? vec2(3.7, 2.6) : vec2(2.8, 1.85));
	tiles.x += mod(floor(tiles.y), 2.0) * 0.5;
	vec2 cell = floor(tiles);
	vec2 inset = min(fract(tiles), 1.0 - fract(tiles));
	float tile = fract(sin(dot(cell, vec2(127.1, 315.7))) * 43758.55);
	float seam = smoothstep(0.012, 0.05, min(inset.x, inset.y) + (grain - 0.5) * 0.063);
	float band = 1.0 - smoothstep(0.06, 0.19, abs(outline + 1.55));
	float stripe = (1.0 - smoothstep(0.07, 0.18, abs(abs(local.x) - (span - 1.55)))) *
		smoothstep(7.5, 13.5, local.y);
	float carving = max(band, stripe) * smoothstep(0.29, 0.51, grain);
	vec3 stone = weathered_stone.rgb * (0.81 + tile * 0.27 + drift * 0.21 + grain * 0.31);
	stone = mix(stone * 0.53, stone, seam);
	stone = mix(stone, stone_inlay.rgb * (0.73 + grain * 0.32), carving * 0.83);
	// A radial register, cut into the surface, points back toward the dial.
	vec2 q = local - vec2(0.0, 2.5);
	float r = length(q);
	float a = atan(q.y, q.x + 0.00001) / TAU;
	float ticks = abs(fract(a * 39.0 + .25) - .5);
	float v = abs(fract(a * 9.0 + .5) - .5);
	float radius = landscape_style == 6 || landscape_style == 5 ? 6.55 : 8.55;
	float ring = abs(r - radius);
	float groove = min(abs(ring - .48),abs(ring - .77));
	float chevron = abs(r - radius + v * 2.1 - .38);
	float cut = min(groove, min(chevron, ticks * 1.25 + step(.45,ring)));
	float engraving = 1.0 - smoothstep(.052,.10,cut);
	float shadow = 1.0 - smoothstep(.10,.16,cut);
	stone *= 1.0 - shadow * .56;
	stone = mix(stone, stone_inlay.rgb, engraving * .89);
	float clean = mix(.52,.97,smoothstep(.25,.68,drift));
	if (landscape_style == 7) {
		stone *= vec3(.86,.94,.98);
		clean = 1.0;
	} else if (landscape_style == 6 || landscape_style == 5 || landscape_style == 4) {
		clean *= smoothstep(.28,.63,grain * .6 + drift * .4 + engraving * .14);
	} else if (landscape_style == 3) {
		clean *= smoothstep(.16,.66,grain);
	}
	return mix(ground, stone, exposed * clean);
}

void fragment() {
	vec2 p = lpos.xz;
	float macro = texture(macro_noise, p * 0.0045).r;
	float macro2 = texture(macro_noise, p * 0.021 + vec2(0.37, 0.11)).r;
	vec4 w = splat;
	// sharpen transitions with a little noise so blends are not linear smears
	w = clamp(w + (macro2 - 0.5) * 0.35 * step(0.02, w), 0.0, 1.0);
	w = w * w;
	w /= (w.r + w.g + w.b + w.a + 0.0001);
	vec3 c0 = layer(albedo0, p, uvs0) * tint0.rgb;
	vec3 c1 = layer(albedo1, p, uvs1) * tint1.rgb;
	vec3 c2 = layer(albedo2, p, uvs2) * tint2.rgb;
	vec3 c3 = layer(albedo3, p, uvs3) * tint3.rgb;
	vec3 col = c0 * w.r + c1 * w.g + c2 * w.b + c3 * w.a;
	col *= mix(0.82, 1.16, macro);
	float gloss = rough_base;
	if (landscape_style != 0) {
		float grain = texture(macro_noise, p * .14 + vec2(.12, .76)).r;
		float cloud = texture(macro_noise, p * .005 + breeze * vec2(.0012,.00056)).r;
		float broad = smoothstep(.23, .77, macro);
		// UV.x measures metres from the road shoulder on the playable grid.
		float shoulder = UV.y > .5 ? UV.x : 32.;
		float path = 1. - smoothstep(-1.4,.93,shoulder + 1.15*(grain-.48));
		float patch = smoothstep(.3,.69, grain * .38 + macro2 * .62);
		if (landscape_style == 1 || landscape_style == 8) {
			float drift = sin(dot(p,vec2(.65,1.2)) + macro2 * 7. + grain * .8);
			col *= mix(vec3(.83,.57,.41), vec3(1.18,1.11,1.04), broad);
			col *= 1.0 + drift * .045 * (1. - w.a);
			float rut = 1. - smoothstep(.09,.41,abs(shoulder + 1.8 + .16 * drift));
			float wash = smoothstep(.14,.57,macro2 + .2*grain);
			col *= 1. - (.28 * path + .17 * rut) * (.56 + .44 * wash);
			if (landscape_style == 8) {
				float strata = smoothstep(.28,.53,macro2 + grain * .095);
				col *= mix(vec3(.63,.45,.46),vec3(1.08,.94,.85),strata);
			}
		} else if (landscape_style == 2) {
			col *= mix(vec3(.46,.66,.67), vec3(1.17,1.14,.95), broad);
		} else if (landscape_style == 3) {
			col *= mix(vec3(.45,.41,.43), vec3(1.22,1.06,.94),patch);
			col *= 1. - path * .31;
			float lava = (1.0 - smoothstep(.15,2.1,lpos.y-sea)) * (.5 + grain * .6);
			float fracture = 1. - smoothstep(.015,.047,abs(grain + macro2 * .33 - .66));
			EMISSION = vec3(1.,.124,.011) * lava * (.19 + .92 * fracture);
		} else if (landscape_style == 4) {
			float wet = smoothstep(.54,.61,macro2 * .72 + grain * .28);
			gloss = mix(.54,.19,wet);
			col *= mix(vec3(.61,.64,.72),vec3(1.11,1.08,1.13),patch) * (1.0 - wet * .35);
		} else if (landscape_style == 5) {
			col *= mix(vec3(.74,.87,1.12),vec3(1.13,1.14,1.09),patch);
			col = mix(col, vec3(.68,.77,.9), smoothstep(.62,.84,grain + w.b * .31) * .5);
			col = mix(col,vec3(.22,.29,.39) * (.53 + grain*.92),path*.47);
		} else if (landscape_style == 6) {
			col *= mix(vec3(.28,.65,.69),vec3(1.36,1.18,.93),patch);
			float pollen = smoothstep(.71,.8,grain) * (1.0 - patch * .85);
			EMISSION = vec3(.05,.34,.245) * pollen;
		} else if (landscape_style == 9) {
			col *= mix(vec3(.78,.81,.48), vec3(1.1,1.01,.87),broad);
			// Paired wheel ruts follow the signed distance to the farm road.
			float rut = 1. - smoothstep(.09,.33,abs(shoulder+1.2+.22*grain));
			col = mix(col,vec3(.28,.154,.065)*(.76+.47*grain-.43*rut),.84*path);
		} else if (landscape_style == 10) {
			col *= mix(vec3(.47,.78,.77), vec3(1.05,1.13,1.06),patch);
			col = mix(col,vec3(.38,.29,.19)*(.72+grain*.52), path*.72);
		} else if (landscape_style == 11) {
			vec2 slab = abs(fract(p*vec2(.45,.73))-.5);
			float seam = smoothstep(.45,.491,max(slab.x,slab.y));
			col = mix(col,vec3(.219,.207,.193)*(.69+.52*grain-seam*.23),path*.9);
			float verge = 1.-smoothstep(.04,.18,abs(shoulder+.52));
			col = mix(col,vec3(.43,.34,.21),verge*.71);
		} else if (landscape_style == 7) {
			// The municipal paving follows the actual route to the city.
			vec2 tile = abs(fract(p * .43) - .5);
			float edge = smoothstep(.46,.497,max(tile.x,tile.y));
			vec3 panels = vec3(.29,.36,.39) * (.87 + grain * .19 - edge * .31);
			float curb = 1. - smoothstep(.27,.36,abs(shoulder+.49));
			float inlay = 1. - smoothstep(.051,.119,abs(shoulder+.55));
			col = mix(col,panels,1.-smoothstep(-.18,.18,shoulder));
			col = mix(col,vec3(.038,.092,.146),curb);
			col = mix(col,stone_inlay.rgb,inlay);
			EMISSION = stone_inlay.rgb * .74 * inlay;
		}
		if (landscape_style == 4 || landscape_style == 5 || landscape_style == 6 || landscape_style == 7 || landscape_style == 2) {
			float shore = 1.0 - smoothstep(.04,.8,lpos.y - sea + (grain - .5) * .42);
			col *= mix(vec3(1.),vec3(.47,.56,.61),shore);
			gloss *= 1.0 - .6 * shore;
		}
		if (near_detail) {
			float cliff = smoothstep(.13,.69,1.0-wnormal.y);
			if (cliff>.001) {
				// Project a cliff face in elevation, avoiding long stretched texels.
				float side = smoothstep(.16,.83,abs(wnormal.x));
				vec3 wall = mix(texture(albedo2, lpos.xy*.09).rgb,texture(albedo2, lpos.zy*.09).rgb,side);
				if (landscape_style==4 || landscape_style==5) {
					wall = texture(albedo0, vec2(p.x+p.y,-lpos.y)*.116).rgb*vec3(.74,.84,.95);
				} else {
					wall *= tint2.rgb;
				}
				float band = lpos.y*.69 + macro2*2.6 + grain*.24 + .23*sin(dot(p,vec2(.071,.13)));
				float seam = smoothstep(.06,.15,abs(fract(band)-.5));
				wall *= (.71+.29*seam)*(.91+.16*sin(band*2.53));
				if (landscape_style==1 || landscape_style==8) {
					wall *= landscape_style==1 ? vec3(1.13,.87,.69) : vec3(1.07,.64,.52);
				}
				col = mix(col,wall,cliff*.81);
			}
			float damp = 1.0-smoothstep(.28,2.8,lpos.y-sea+(grain-.5)*1.7);
			float soil = texture(macro_noise, p*.33 + vec2(.23,.41)).r;
			if (landscape_style==1 || landscape_style==8) {
				// Wind-combed sand and pockets of dark silt along the wadis.
				float fold = dot(p,vec2(1.81,4.46))+2.22*macro2+.32*grain;
				float rib = sin(fold)+.32*sin(fold*2.);
				col *= 1.+rib*.088*(1.-path)*(1.-cliff)*smoothstep(.25,.62,macro2);
				col *= mix(vec3(1.),vec3(.48,.53,.47),damp);
				gloss -= .54*damp;
			} else if (landscape_style==2 || landscape_style==6 || landscape_style==7 || landscape_style==10) {
				// Clearings, leaf litter and wind moving the canopy's dappled shadows.
				float light = texture(macro_noise,p*.055+vec2(.0064,.0037)*breeze).r;
				float dapples = smoothstep(.32,.56,light*.72+soil*.28);
				col *= mix(vec3(.82,.89,.95),vec3(1.06,1.1,1.),dapples);
				float leaf = smoothstep(.71,.82,soil+.08*macro2)*smoothstep(.35,.74,grain);
				col = mix(col,vec3(.26,.154,.066),leaf*.39*(1.-path));
				if (landscape_style!=7) {
					col *= 1.-.25*path;
					float track = 1.-smoothstep(.08,.35,abs(shoulder+1.42+grain*.32));
					col *= 1.-.18*track*smoothstep(.21,.64,soil);
				}
			} else if (landscape_style==5) {
				col += vec3(.16,.18,.22)*smoothstep(.73,.83,soil)*w.b;
			} else if (landscape_style==3) {
				EMISSION *= .91+.17*sin(macro2*18.+breeze*1.13);
			}
		}
		col = gate_paving(p, grain, macro2, col);
		// Moving penumbra through the canopy. Keep essential paving readable.
		float shade = landscape_style == 6 ? .48 : (landscape_style == 1 ? .12 : .26);
		col *= mix(1.0-shade,1.07,smoothstep(.28,.68,cloud));
	} else {
		col = mix(col, col * vec3(1.06, 1.0, 0.92), macro2 * 0.5);
	}
	ALBEDO = col;
	vec3 n0 = texture(normal0, p * uvs0).xyz * 2.0 - 1.0;
	vec3 n1 = texture(normal1, p * uvs1).xyz * 2.0 - 1.0;
	vec3 n2 = texture(normal2, p * uvs2).xyz * 2.0 - 1.0;
	vec3 n3 = texture(normal3, p * uvs3).xyz * 2.0 - 1.0;
	vec3 nm = n0 * w.r + n1 * w.g + n2 * w.b + n3 * w.a;
	vec3 wn = normalize(wnormal + vec3(nm.x, 0.0, -nm.y) * 0.9);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ROUGHNESS = gloss;
	SPECULAR = 0.3;
}
