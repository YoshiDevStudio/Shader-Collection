//This is applied to a size (2, 2) quad attached to the Camera as a post processing effect
shader_type spatial;
render_mode unshaded;

uniform sampler2D screenTex : hint_screen_texture, repeat_disable, filter_nearest;
uniform sampler2D depthTex : hint_depth_texture, repeat_disable, filter_nearest;

//change to match amount of circles present
const int numCircles = 5;
uniform vec3[numCircles] circlesCenter;
uniform float[numCircles] circlesRadius;

uniform vec3 cameraPos = vec3(0.0, 0.0, 3.0);
//eulerAngles measured in radians
uniform vec3 cameraEulerAngles = vec3(0.0);

uniform vec3 lightPos = vec3(2.0, -5.0, 3.0);

uniform int stepCount = 128;
//epsilon
uniform float epsilon = 0.01;

//camera near plane distance
uniform float nearDst = 0.05;
//max trace limit and camera far plane distance
uniform float maxDst = 4000.0;

uniform float normal_epsilon = 0.001;
uniform float fov = 75;

uniform float sdf_alpha = 1.0;
uniform float blending_value = 1.0;
uniform float power = 1.0;

float smoothMin(float dstA, float dstB, float k)
{
	float h = max(k - abs(dstA - dstB), 0) / k;
	return min(dstA, dstB) - h * h * h * k * 1.0 / 6.0;
}

float signedDstToSphere(vec3 p, vec3 center, float radius)
{
	return length(p - center) - (radius);
}

float signedDstToCube(vec3 p, vec3 center, vec3 size)
{
	vec3 offset = abs(p - center) - size;
	
	float unsignedDst = length(max(offset, 0));
	
	float dstInsideBox = max(max(min(offset.x, 0), min(offset.y, 0)), min(offset.z, 0));
	return unsignedDst + dstInsideBox;
}

float donut(vec3 p, vec3 center, vec2 t)
{
	vec2 q = vec2(length(p.xz - center.xz) - t.x, p.y - center.y);
	return length(q) - t.y;
}

float mandelbulb(vec3 p)
{
	vec3 z = p;
	float dr = 1.0;
	float r;
	
	for(int i = 0; i < 15; i++)
	{
		r = length(z);
		if(r > 2.0)
			break;
		
		float theta = acos(z.z / r) * power;
		float phi = atan(z.y, z.x) * power;
		float zr = pow(r, power);
		dr = pow(r, power - 1.0) * power * dr + 1.0;
		
		z = zr * vec3(sin(theta) * cos(phi), sin(phi) * sin(theta), cos(theta));
		z += p;
	}
	return 0.5 * log(r) * r / dr;
}

//add sdfs here to render them
float signedDstToScene(vec3 p)
{
	float dstToScene = maxDst;
	
	for(int i = 0; i < numCircles; i++)
	{
		vec3 center = vec3(circlesCenter[i].x, -circlesCenter[i].y, -circlesCenter[i].z);
		float dstToCircle = signedDstToSphere(p, circlesCenter[i], circlesRadius[i]);
		dstToScene = smoothMin(dstToCircle, dstToScene, blending_value);
	}
	return dstToScene;
}

vec3 calculateNormal(vec3 p)
{
    vec3 smallStep = vec3(normal_epsilon, 0.0, 0.0);

    float gradientX = signedDstToScene(p + smallStep.xyy) - signedDstToScene(p - smallStep.xyy);
    float gradientY = signedDstToScene(p + smallStep.yxy) - signedDstToScene(p - smallStep.yxy);
    float gradientZ = signedDstToScene(p + smallStep.yyx) - signedDstToScene(p - smallStep.yyx);

    vec3 normal = vec3(gradientX, gradientY, gradientZ);

    return normalize(normal);
}

float raymarch(vec3 rayOrigin, vec3 rayDir, float depth)
{
	float totalDistanceTraveled = 0.0;
	for(int i = 0; i < stepCount; i++)
	{
		vec3 current_pos = rayOrigin + rayDir * totalDistanceTraveled;
		
		float dstToClosest = signedDstToScene(current_pos);
		totalDistanceTraveled += dstToClosest;
		
		if(totalDistanceTraveled >= depth - 0.01)
			totalDistanceTraveled = maxDst;
		if(totalDistanceTraveled >= maxDst || abs(totalDistanceTraveled) <= epsilon) // miss
		{
			break;
		}
		
	}
	return totalDistanceTraveled;
}

mat2 rot2D(float angle)
{
	float s = sin(angle);
	float c = cos(angle);
	return mat2(vec2(c, -s), vec2(s, c));
}

void vertex()
{
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	vec2 resolution = VIEWPORT_SIZE;
	float aspect = resolution.x / resolution.y;
	vec2 uv = SCREEN_UV * 2.0 - 1.0;
	//sdfs would be distorted on the x axis without this
	uv.x *= aspect;
	
	float depth = texture(depthTex, SCREEN_UV).x;
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	view.xyz /= view.w;
	float linearDepth = -view.z;
	
	vec3 rayOrigin = vec3(cameraPos.x, -cameraPos.y, -cameraPos.z);
	vec3 rayDir = normalize(vec3(uv, 1.0 / tan(radians(fov) / 2.0)));
	
	//Vertical Camera Rotation
	rayDir.yz *= rot2D((cameraEulerAngles.x));
	//Horizontal Camera Rotation
	rayDir.xz *= rot2D((cameraEulerAngles.y));
	
	float dst = raymarch(rayOrigin, rayDir, linearDepth);
	if(dst >= maxDst) discard;
	
	vec3 world = rayOrigin + rayDir * dst;
	
	//Basic Lighting
	vec3 normal = calculateNormal(world);
	
	vec3 dirToLight = normalize(world - lightPos);
	float diffuse = max(0.1, dot(normal, -dirToLight));

	ALBEDO = vec3(1.0f, 0.0f, 0.0f) * diffuse;
}
