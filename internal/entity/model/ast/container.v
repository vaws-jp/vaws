module ast

pub struct Container {
	ElementBase
	Layout
pub mut:
	kind       ContainerKind
	catalog_id ?string
	children   []Element
}
