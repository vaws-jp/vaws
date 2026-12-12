module ast

import internal.entity.model.common

pub struct Row {
pub mut:
	kind   RowKind
	height common.Dimension
	cells  []Cell
}
