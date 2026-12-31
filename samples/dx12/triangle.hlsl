// A triangle without a vertex buffer: the corners are computed from the vertex index.

cbuffer Constants : register(b0) {
	float angle;
	float aspect; // width / height of the window
};

struct Vertex {
	float4 position : SV_Position;
	float3 color : COLOR;
};

Vertex vs_main(uint id : SV_VertexID) {
	static const float3 colors[3] = { float3(1, 0.2, 0.2), float3(0.2, 1, 0.2), float3(0.2, 0.4, 1) };
	// corners are a third of a turn apart, going clockwise on screen
	float corner = angle - id * 2.0943951;

	Vertex vertex;
	vertex.position = float4(cos(corner) * 0.7 / aspect, sin(corner) * 0.7, 0, 1);
	vertex.color = colors[id];
	return vertex;
}

float4 ps_main(Vertex vertex) : SV_Target {
	return float4(vertex.color, 1);
}
