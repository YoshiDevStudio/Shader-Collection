shader_type spatial;

uniform float displacementAmount = 50;

void vertex()
{
	//Vertex Model to View Space
	vec3 pos = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	pos = floor(pos * displacementAmount) / displacementAmount;
	//Vertex View to Clip Space
	POSITION = (PROJECTION_MATRIX * vec4(pos, 1.0));
}