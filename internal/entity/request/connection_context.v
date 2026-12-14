module request

import internal.entity.model.ast
import internal.entity.model.common
import internal.config

pub struct ConnectionContext {
pub mut:
	connection     ast.Node
	index          int
	kind           string
	stroke_style   string
	source_id      string
	target_id      string
	source         common.Point
	target         common.Point
	points         []common.Point
	theme          string
	settings       config.Settings
	connections    []ast.Node
	centers        map[string]common.Point
	bounds         map[string]common.Bounds
	ports          map[string]bool
	endpoint_ids   map[string]string
	anchor_counts  map[string]int
	anchor_objects map[string]bool
}
