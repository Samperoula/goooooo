shader_type canvas_item;
render_mode unshaded;

uniform float encendido : hint_range(0.0, 1.0) = 0.0;
uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float fuerza_lineas : hint_range(0.0, 0.4) = 0.065;
uniform float curvatura : hint_range(0.0, 0.10) = 0.022;
uniform float vineta : hint_range(0.0, 0.5) = 0.23;

float grano(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * vec3(0.1031, 0.1030, 0.0973));
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 centro = UV * 2.0 - 1.0;
	vec2 tubo = centro * (1.0 + curvatura * dot(centro, centro));
	vec2 uv_tubo = tubo * 0.5 + 0.5;
	vec2 px = floor(uv_tubo / TEXTURE_PIXEL_SIZE);
	vec3 juego = texture(TEXTURE, clamp(uv_tubo, vec2(0.0), vec2(1.0))).rgb;

	float pulso = floor(TIME * 36.0);
	vec2 semilla = vec2(pulso * 37.61, pulso * 61.37);
	float fino = grano(floor(px / vec2(2.0, 2.0)) + semilla);
	float grueso = grano(floor(px / vec2(6.0, 3.0)) + semilla.yx * 0.57);
	float interferencia = grano(vec2(floor(px.y / 2.0), pulso * 1.47));
	float banda = exp(-abs(fract(uv_tubo.y + TIME * 0.28) - 0.24) * 22.0);
	float brillo_nieve = fino * 0.51 + grueso * 0.24 + interferencia * 0.15 + banda * 0.12;
	vec3 nieve = vec3(brillo_nieve) * vec3(0.98, 1.04, 1.08);
	vec3 color_tubo = mix(juego, nieve, estatica);
	color_tubo *= 1.0 - mod(px.y, 2.0) * fuerza_lineas;
	color_tubo *= 1.0 - smoothstep(0.35, 1.4, length(centro)) * vineta;

	float ancho = mix(0.007, 1.04, smoothstep(0.0, 0.27, encendido));
	float alto = mix(0.006, 1.04, smoothstep(0.25, 1.0, encendido));
	float apertura_x = 1.0 - smoothstep(ancho - 0.005, ancho + 0.005, abs(centro.x));
	float apertura_y = 1.0 - smoothstep(alto - 0.005, alto + 0.005, abs(centro.y));
	float destello = (1.0 - smoothstep(0.25, 0.66, encendido)) * 0.42;
	float mascara = apertura_x * apertura_y * smoothstep(0.0, 0.035, encendido);
	mascara *= step(max(abs(tubo.x), abs(tubo.y)), 1.0);
	COLOR = vec4(clamp(color_tubo + vec3(destello), 0.0, 1.0) * mascara, 1.0);
}
