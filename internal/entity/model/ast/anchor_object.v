module ast

import internal.entity.model.common

pub struct AnchorObject {
	common.Identity
pub:
	bounds          common.Bounds
	points_per_side int
}
