shader_type spatial;

uniform vec4 shellColor : source_color;
uniform float density = 200;
uniform float colorAttenuation = 0.5;
uniform float thickness = 2;

//curvature
uniform float curvature;
//Range of 0-1
uniform float displacementStrength;
uniform vec3 shellDirection;

//Range of 0-1
uniform float noiseBias = 0.1;

//set by script
uniform float planeHeight = 0;
uniform float shellCount;
uniform float shellIndex;

float hash(uint n) {
				// integer hash copied from Hugo Elias
				n = (n << 13U) ^ n;
				n = n * (n * n * 15731U + 0x789221U) + 01376312589U;
				return float(n & uint(0x7fffffffU)) / float(0x7fffffff);
			}

void vertex() {
	VERTEX += (NORMAL * planeHeight);
	
	float k = pow(shellIndex / shellCount, curvature);
	VERTEX += shellDirection * k * displacementStrength;
}

void fragment() {
	vec2 newUV = UV * density;
	vec2 localUV = fract(newUV) * 2.0 - 1.0;
	float dstFromCenter = length(localUV);
	
	uvec2 tid = uvec2(newUV);
	uint seed = uint(tid.x + 100U * tid.y + 100U * 10U);
	float rng = clamp(hash(seed) + noiseBias, 0.0, 1.0);
	
	float h = shellIndex / shellCount;
	if(dstFromCenter > thickness * (rng - h) && shellIndex > 0.0)
	{
		discard;
	}
	ALBEDO = shellColor.xyz * pow(planeHeight, colorAttenuation);
}