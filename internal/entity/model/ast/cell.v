module ast

import internal.entity.model.common

pub struct Cell {
	common.Identity
	common.Style
	Layout
pub mut:
	rowspan  int = 1
	colspan  int = 1
	children []Element
}
