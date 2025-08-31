shader_type spatial;
render_mode world_vertex_coords, cull_back;

const float PI = 3.1415926;

//waves are organized in (dir, amplitude, wavelength)
uniform vec4 wave_a = vec4(1, 0, 0.5, 10);
uniform vec4 wave_b = vec4(0, 1, 0.25, 20);
uniform vec4 wave_c;

uniform float brightness = 0.75;
uniform vec4 shallow_water_color : hint_color;
uniform vec4 deep_water_color : hint_color;
uniform vec4 foam_color : hint_color;

uniform float depth_multiplier = 0.3;

//used for foam
uniform float edge_scale = 0.1;
uniform float near = 0.1;
uniform float far = 100.0;

uniform float alpha = 0.7;


float rim(float depth)
{
	depth = 2.0 * depth - 1.0;
	return near * far / (far + depth * (near - far));
}


vec3 GerstnerWave(vec4 wave, vec3 pos, inout vec3 tangent, inout vec3 binormal)
{
	float amplitude = wave.z;
	float wavelength = wave.w;
	float k = 2.0 * PI / wavelength;
	float c = sqrt(9.8 / k);
	vec2 d = normalize(wave.xy);
	float f = k * (dot(d, pos.xz) - c * TIME);
	float a = amplitude / k;
	
	tangent += vec3(-d.x * d.x * (amplitude * sin(f)), d.x * (amplitude * cos(f)), -d.x * d.y * (amplitude * sin(f)));
	binormal += vec3(-d.x * d.y * (amplitude * sin(f)), d.y * (amplitude * cos(f)), -d.y * d.y * (amplitude * sin(f)));
	
	return vec3(d.x * (a * cos(f)), a * sin(f), d.y * (a * cos(f)));
}


void vertex()
{
	vec3 grid_point = VERTEX;
	vec3 tangent = vec3(1, 0, 0);
	vec3 binormal = vec3(0, 0, 1);
	vec3 p = grid_point;
	p += GerstnerWave(wave_a, grid_point, tangent, binormal);
	p += GerstnerWave(wave_b, grid_point, tangent, binormal);
	p += GerstnerWave(wave_c, grid_point, tangent, binormal);
	
	
	vec3 normal = normalize(cross(binormal, tangent));
	NORMAL = normal;
	VERTEX = p;
}


void fragment()
{
	//flat shading
	NORMAL = normalize(cross(dFdx(VERTEX), dFdy(VERTEX)));
	
	float z_depth = rim(texture(DEPTH_TEXTURE, SCREEN_UV).x);
	float z_pos = rim(FRAGCOORD.z);
	float depth = z_depth - z_pos;
	
	vec3 water_color = mix(shallow_water_color.xyz, deep_water_color.xyz, clamp(depth * depth_multiplier, 0.0, 1.0));
	vec3 water_outline = mix(foam_color.xyz, water_color, clamp(step(edge_scale, depth), 0.0, 1.0));
	
	ALBEDO = (water_color + water_outline) * brightness;
	
	ROUGHNESS = 0.3;
	SPECULAR = 1.0;
	ALPHA = alpha;
}