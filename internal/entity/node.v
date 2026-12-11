module entity

pub struct Node {
pub mut:
	tag      string
	attrs    map[string]string
	children []Node
	text     string
}

pub fn (node Node) attr(name string) string {
	return node.attrs[name] or { '' }
}
