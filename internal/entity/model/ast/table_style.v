module ast

import internal.entity.model.common

pub struct TableStyle {
pub mut:
	header_style common.Style
	body_style   common.Style
	cell_padding common.Insets
	striped      bool
}
