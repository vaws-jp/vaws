module ast

pub struct Container {
	ElementBase
	Layout
pub mut:
	stacked    bool
	kind       ContainerKind
	catalog_id ?string
	children   []Element
}
