module ast

import internal.entity.model.common

pub struct ElementBase {
	common.Identity
	common.Geometry
	common.Style
	common.Display
}
