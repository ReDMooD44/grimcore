shader_type canvas_item;

// Zehirli su (TrapSkins takıyor): yüzeyde dalgalanan parlak çizgi, aşağı
// indikçe koyulaşan yeşil. Piksel görünüşü için yerel koordinat 2 piksellik
// kareye yuvarlanıyor. Polygon2D'nin dokusu yok; köşe konumu yerel olarak
// geçiriliyor (yüzey y=0, dip y=depth).

uniform float depth = 80.0;
uniform vec4 surface_color : source_color = vec4(0.62, 0.95, 0.35, 0.95);
uniform vec4 top_color : source_color = vec4(0.25, 0.62, 0.18, 0.75);
uniform vec4 deep_color : source_color = vec4(0.06, 0.2, 0.08, 0.9);

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = floor(local / 2.0) * 2.0;
	float wave = sin(p.x * 0.07 + TIME * 2.2) * 1.6 + sin(p.x * 0.19 - TIME * 1.4) * 0.9;
	float line = p.y - (wave + 3.0);
	if (line < -1.0) {
		discard;
	}
	float t = clamp(p.y / max(depth, 1.0), 0.0, 1.0);
	vec4 body = mix(top_color, deep_color, t);
	// Derinde yavaşça kayan açık lekeler.
	float glow = step(0.93, fract(sin(dot(floor((p + vec2(TIME * 6.0, 0.0)) / 6.0), vec2(12.9898, 78.233))) * 43758.5453));
	body.rgb += glow * 0.08 * (1.0 - t);
	COLOR = line < 2.0 ? surface_color : body;
}
