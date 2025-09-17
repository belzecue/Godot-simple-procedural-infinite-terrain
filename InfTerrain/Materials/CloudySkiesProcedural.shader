/*
Procedural sky panorama cloud shader by https://www.reddit.com/user/Tsar333/
Posted to: https://www.reddit.com/r/godot/comments/eo47cr/godot_sky_shader_3d/

Node Setup:
	
WorldEnvironment
-- Viewport
---- ColorRect


	WorldEnvironment
	- Resource > Local To Scene: on
	- Mode: sky
	- Sky: Panorama Sky

		Panorama Sky
		- Viewport Path: WorldEnvironment/Viewport
		- Resource > Local To Scene: on

	Viewport
	- Size: 1024x512
	- HDR: on
	- Disable 3d: on
	- Usage: 2D
	- V Flip: off

	ColorRect:
	- Color: White
	- Anchor: 0,0,1,1
	- Margin: 0,0,0,0
	- Material: a shader material with this shader

*/

shader_type canvas_item;

uniform float speed = 0.02; // cloud movement speed (used to minimize TIME factor)
uniform float cloudscale = 0.1; // from 0.0 (big clouds) to 0.5 (small clouds)
// uniform sampler2D gradsky;


vec3 hash(vec3 p) {
	p = vec3(dot(p, vec3(127.1, 311.7, 74.7)), dot(p, vec3(269.5, 183.3, 246.1)), dot(p, vec3(113.5, 271.9, 124.6)));
	return -1.0 + 2.0 * fract(sin(p) * 43758.5453123);
}


float noise(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(
			mix(
				dot(hash(i + vec3(0.0, 0.0, 0.0)), f - vec3(0.0, 0.0, 0.0)),
				dot(hash(i + vec3(1.0, 0.0, 0.0)), f - vec3(1.0, 0.0, 0.0)),
				u.x
			),
			mix(
				dot(hash(i + vec3(0.0, 1.0, 0.0)), f - vec3(0.0, 1.0, 0.0)),
				dot(hash(i + vec3(1.0, 1.0, 0.0)), f - vec3(1.0, 1.0, 0.0)),
				u.x
			),
			u.y
		),
		mix(
			mix(
				dot(hash(i + vec3(0.0, 0.0, 1.0)), f - vec3(0.0, 0.0, 1.0)),
				dot(hash(i + vec3(1.0, 0.0, 1.0)), f - vec3(1.0, 0.0, 1.0)),
				u.x
			),
			mix(
				dot(hash(i + vec3(0.0, 1.0, 1.0)), f - vec3(0.0, 1.0, 1.0)),
				dot(hash(i + vec3(1.0, 1.0, 1.0)), f - vec3(1.0, 1.0, 1.0)),
				u.x
			),
			u.y
		),
		u.z
	);
}


float fbm(vec3 n) {
	mat3 m = mat3(vec3(1.6,1.2,1.0),vec3(-1.2,1.6,1.0),vec3(1.6,1.2,1.0));
	float total = 0.0, amplitude = 0.1;
	for (int i = 0; i < 7; i++){
		total += noise(n) * amplitude;
		n = m * n;
		amplitude *= 0.4;
	}
	return total;
}


void fragment() {
	//  converts the UVs into Cartesian coordinates (unit vec3 replaces UV) to apply it to a sphere shape or panoramasky
	float theta = UV.y * 3.14159;
	float phi = UV.x * 3.14159 * 2.0;
	vec3 unit = vec3(0.0, 0.0, 0.0);
	unit.x = sin(phi) * sin(theta);
	unit.y = cos(theta) * -1.0;
	unit.z = cos(phi) * sin(theta);
	unit = normalize(unit);

	// cloud movement and warping (using Fractal Brownian Motion)
	float q = fbm(unit*0.5);
	unit +=q-TIME*speed;

	// making n the noise factor, with rough edges
	float n = noise(unit * 5.0) * 0.5;
	n += noise(unit * 10.0) * 0.25;
	n += noise(unit * 20.0) * 0.125;
	n += noise(unit * 40.0) * 0.0625;

	// rendering the clouds by mixing a blue with white, via a smoothstep and based on the noise calculated above
	vec3 col=mix(vec3(0.2, 0.3, 0.8), vec3(0.4, 0.4, 0.4), smoothstep(-0.1, cloudscale, n));

	// horizon is between UV.y 0.51 and UV.y 0.475 / let's mix clouds and sky by a factor of 1.0 to 0.0 between these values (very unclean method)
	if (UV.y<0.51){col=mix(vec3(0.2, 0.3, 0.8),col,0.9);}
	if (UV.y<0.505){col=mix(vec3(0.2, 0.3, 0.8),col,0.8);}
	if (UV.y<0.5){col=mix(vec3(0.2, 0.3, 0.8),col,0.7);}
	if (UV.y<0.495){col=mix(vec3(0.2, 0.3, 0.8),col,0.6);}
	if (UV.y<0.49){col=mix(vec3(0.2, 0.3, 0.8),col,0.5);}
	if (UV.y<0.485){col=mix(vec3(0.2, 0.3, 0.8),col,0.4);}
	if (UV.y<0.48){col=mix(vec3(0.2, 0.3, 0.8),col,0.1);}
	if (UV.y<0.475){col=vec3(0.2, 0.3, 0.8);}

	COLOR.xyz = col;
}
