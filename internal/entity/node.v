module entity

pub struct Node {
pub mut:
	tag      string
	attrs    map[string]string
	children []Node
	text     string
}

pub fn (rcvr Node) attr(name string) string {
	return rcvr.attrs[name] or { '' }
}
