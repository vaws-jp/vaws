module ast

pub struct Node {
pub mut:
	stacked  bool
	tag      string
	attrs    map[string]string
	children []Node
	text     string
	segments []NodeSegment
}

pub enum NodeSegmentKind {
	element
	text
	cdata
}

pub struct NodeSegment {
pub:
	kind        NodeSegmentKind
	child_index int
	content     string
}

pub fn (rcvr Node) attr(name string) string {
	return rcvr.attrs[name] or { '' }
}
