shader_type canvas_item;
render_mode unshaded;

// Every quad is emitted top-left, top-right, bottom-right, bottom-left, so
// the first two vertices are the free ends that bend in the wind.
void vertex() {
	if (VERTEX_ID % 4 < 2) {
		float gust = 0.6 + 0.4 * sin(TIME * 0.5 + VERTEX.x * 0.0021);
		VERTEX.x += gust * (2.1 * sin(TIME * 1.9 + VERTEX.x * 0.021 + VERTEX.y * 0.034)
			+ 0.8 * sin(TIME * 4.3 + VERTEX.y * 0.09));
	}
}
