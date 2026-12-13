module ast

import internal.entity.model.common

pub struct Layer {
	common.Identity
	common.Display
	Layout
pub mut:
	children    []Element
	connections []Connection
	anchors     []AnchorObject
}
