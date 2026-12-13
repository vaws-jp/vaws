module ast

import internal.entity.model.common

pub struct Connection {
	common.Identity
	common.Display
pub mut:
	source   Endpoint
	target   Endpoint
	parallel int = 1
	style    common.LineStyle
	routing  Routing
}
