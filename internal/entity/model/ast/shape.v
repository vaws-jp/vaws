module ast

pub struct Shape {
	ElementBase
pub mut:
	kind  ShapeKind
	ports []Port
}
