module ast

import internal.entity.model.common

pub struct Column {
pub mut:
	width common.Dimension
	align common.Alignment
}
