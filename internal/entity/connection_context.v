module entity

pub struct ConnectionContext {
pub mut:
	connection   Node
	index        int
	kind         string
	stroke_style string
	source_id    string
	target_id    string
	source       Point
	target       Point
	points       []Point
	theme        string
	connections  []Node
	centers      map[string]Point
	bounds       map[string]Bounds
	ports        map[string]bool
}
