shader_type canvas_item;
render_mode unshaded;
// Ground that is about to be hit. One art pixel is one pixel of the world, as with everything else.
// The same shapes are measured in Telegraph.gd, which decides who gets hit.

uniform int shape = 0; // 0 circle, 1 ring, 2 cone, 3 lane
uniform vec2 dir = vec2(1.0, 0.0);
uniform float reach = 40.0; // Radius, or length of a lane
uniform float other = 0.0; // Hole of a ring, half the angle of a cone, half the width of a lane
uniform float progress = 0.0; // 1: now
uniform float burst = -1.0; // After it has struck: 0 to 1
uniform float strength = 1.0;
uniform float sight[96]; // How far it reaches in every direction before there is a wall
uniform vec4 tint : source_color = vec4(1.0, 0.16, 0.12, 1.0);

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	vec2 p = floor(at) + 0.5;
	float turn = (atan(p.y, p.x) / TAU + 1.0) * 96.0;
	int ray = int(turn);
	float open = mix(sight[ray % 96], sight[(ray + 1) % 96], fract(turn));
	p = vec2(dot(p, dir), dot(p, vec2(-dir.y, dir.x)));
	float far = length(p);
	float d; // Below zero: inside
	float front; // Where the filling stands when it gets here
	if (shape == 3) {
		d = max(max(-p.x, p.x - reach), abs(p.y) - other);
		front = p.x / reach;
	} else {
		d = far - reach;
		front = far / reach;
		if (shape == 1) {
			d = max(d, other - far);
			front = (far - other) / (reach - other);
		} else if (shape == 2) {
			d = max(d, dot(vec2(p.x, abs(p.y)), vec2(-sin(other), cos(other))));
		}
	}
	vec3 color = tint.rgb;
	float alpha = 0.0;
	if (d > 1.0 || far > open) {
		discard;
	} else if (d > 0.0) { // A dark rim keeps it readable on a bright floor
		color = vec3(0.0);
		alpha = 0.45 * strength;
	} else if (d > -1.5) {
		color = mix(tint.rgb, vec3(1.0, 0.85, 0.7), 0.35);
		alpha = 0.95 * mix(0.6, 1.0, strength);
	} else {
		alpha = 0.13 + 0.22 * exp(d / 5.0); // Glows towards the edge
		if (mod(at.x + at.y - TIME * 9.0, 9.0) < 2.0) {
			alpha += 0.05;
		}
		if (front < progress) {
			alpha += 0.25;
		}
		if (abs(front - progress) * (shape == 1 ? reach - other : reach) < 1.3) {
			color = vec3(1.0, 0.8, 0.5);
			alpha = 0.85;
		}
		alpha *= strength;
	}
	if (burst >= 0.0) {
		color = mix(vec3(1.0, 0.93, 0.75), tint.rgb, min(1.0, burst * 2.0));
		alpha = (1.0 - burst) * 0.8;
	} else if (progress > 0.85) {
		color = mix(color, vec3(1.0, 0.75, 0.55), 0.35);
	}
	COLOR = vec4(color, min(alpha, 1.0));
}
