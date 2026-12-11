shader_type canvas_item;
render_mode unshaded;

uniform float encendido : hint_range(0.0, 1.0) = 1.0;
uniform float estatica : hint_range(0.0, 1.0) = 0.0;
uniform float fuerza_lineas : hint_range(0.0, 0.4) = 0.11;
uniform float curvatura : hint_range(0.0, 0.10) = 0.015;
uniform float vineta : hint_range(0.0, 0.5) = 0.15;

float grano(vec2 punto) {
	return fract(sin(dot(punto, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 centro = UV * 2.0 - 1.0;
	vec2 tubo = centro * (1.0 + curvatura * dot(centro, centro));
	vec2 uv_tubo = tubo * 0.5 + 0.5;
	float color_en_pantalla = step(max(abs(tubo.x), abs(tubo.y)), 1.0);

	vec2 px = floor(uv_tubo / TEXTURE_PIXEL_SIZE);
	vec3 juego = texture(TEXTURE, clamp(uv_tubo, vec2(0.0), vec2(1.0))).rgb;

	float pulso = floor(TIME * 28.0);
	float ruido = grano(px + vec2(pulso * 17.0, pulso * 3.0));
	float fila = grano(vec2(px.y, pulso));
	vec3 nieve = vec3(0.12, 0.16, 0.20) + ruido * 0.59 + fila * 0.10;
	vec3 color_tubo = mix(juego, nieve, estatica);
	color_tubo *= 1.0 - mod(px.y, 2.0) * fuerza_lineas;
	float borde = smoothstep(0.35, 1.40, length(centro));
	color_tubo *= 1.0 - borde * vineta;

	float ancho = mix(0.005, 1.04, smoothstep(0.0, 0.28, encendido));
	float alto = mix(0.009, 1.04, smoothstep(0.22, 1.0, encendido));
	float apertura_x = 1.0 - smoothstep(ancho - 0.004, ancho + 0.004, abs(centro.x));
	float apertura_y = 1.0 - smoothstep(alto - 0.004, alto + 0.004, abs(centro.y));
	float brillo = (1.0 - smoothstep(0.15, 0.65, encendido)) * 0.32;
	float mascara = apertura_x * apertura_y * color_en_pantalla;
	mascara *= smoothstep(0.0, 0.03, encendido);

	COLOR = vec4(clamp(color_tubo + vec3(brillo), 0.0, 1.0) * mascara, 1.0);
}