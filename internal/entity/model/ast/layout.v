module ast

import internal.entity.model.common

pub struct Layout {
pub mut:
	kind    LayoutKind
	align   common.Alignment
	gap     f64
	padding common.Insets
	columns int
}
