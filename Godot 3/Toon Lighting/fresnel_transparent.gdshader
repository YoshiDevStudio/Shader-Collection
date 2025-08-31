shader_type spatial;
render_mode world_vertex_coords, depth_draw_alpha_prepass;

uniform float brightness = 0.25;
uniform float ss_strength = 0.5;
uniform float alpha;

uniform vec4 diffuse_color : hint_color;
uniform vec4 specular_color : hint_color;
uniform vec4 fresnel_color : hint_color;

uniform float specular_smoothness = 50.0;
uniform float specular_brightness;
uniform float specular_detail;

uniform float fresnel_bias = 0;
uniform float fresnel_scale = 10;
uniform float fresnel_power = 7;

uniform sampler2D diffuse_texture;

varying float fresnel;

void fragment()
{
	vec3 I = normalize(VERTEX - VIEW.xyz);
	fresnel =  fresnel_bias + fresnel_scale * pow(1.0 + dot(I, NORMAL), fresnel_power);
	
	ALBEDO = texture(diffuse_texture, UV).xyz * diffuse_color.rgb;
	ALPHA = alpha;
	SSS_STRENGTH = ss_strength;
}

void light()
{
	//Diffuse
	float NdotL = dot(NORMAL, LIGHT);
	vec3 color = mix(ALBEDO, ALBEDO + fresnel_color.rgb, clamp(fresnel * NdotL, 0, 1));
	vec3 spec_color = step(-NdotL, vec3(0));
	
	//NdotL is negative as it didnt let me put a float as the second parameter lol
	color *= step(-NdotL,vec3(0)) * LIGHT_COLOR * ATTENUATION * brightness * color;
	DIFFUSE_LIGHT += color;
	
	//Specular
	float NdotH = dot(NORMAL, normalize(LIGHT + VIEW));
	spec_color *= clamp(pow(NdotH, specular_smoothness),0, 1) * (LIGHT_COLOR * ATTENUATION) * NdotL;
	SPECULAR_LIGHT += (floor(spec_color.x / specular_detail) * specular_brightness) * specular_color.xyz;
}