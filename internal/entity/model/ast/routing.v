module ast

import internal.entity.model.common

pub struct Routing {
pub mut:
	kind   RoutingKind
	points []common.Point
}
