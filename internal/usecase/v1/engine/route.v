module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn orthogonal_route_points(mut input request.RouteContext) []common.Point {
	logger := config.load().logger()
	if input.grid <= 0 || input.grid > config.max_route_grid_size {
		logger.debug('IUVERORP0001', 'invalid grid=${input.grid}')
		return simple_route_points(input.source, input.target)
	}
	input.obstacles = route_obstacles(input.ops, input.source_id, input.target_id)
	simple := simple_route_points(input.source, input.target)
	if route_is_clear(simple, input.obstacles) {
		logger.debug('IUVERORP0002', 'clearance check passed')
		return simple
	}
	input.cells = find_route_cells(mut input)
	if input.cells.len == 0 {
		logger.debug('IUVERORP0003', 'grid search found no route')
		return simple
	}
	return route_points_from_cells(input)
}

fn route_obstacles(ops []common.DrawOp, src string, dst string) []common.Bounds {
	mut obstacles := []common.Bounds{}
	for op in ops {
		if op.id == src || op.id == dst || op.endpoint_alias in [src, dst] {
			continue
		}
		if op.kind in ['rect', 'ellipse'] {
			obstacles << common.Bounds{
				x:      op.x
				y:      op.y
				width:  op.width
				height: op.height
			}
		} else if op.kind == 'item' {
			requested_icon_size := if op.icon_size > 0 {
				op.icon_size
			} else {
				config.default_item_size
			}
			maximum_icon_size := math.min(op.width, op.height * 0.6)
			icon_size := math.min(requested_icon_size, maximum_icon_size)
			label_height := if op.label != '' { config.default_route_label_height } else { 0.0 }
			obstacles << common.Bounds{
				x:      op.x + (op.width - icon_size) / 2 + op.offset_x
				y:      op.y + math.max(0.0, (op.height - icon_size - label_height) / 2) +
					op.offset_y
				width:  icon_size
				height: icon_size + label_height
			}
		}
	}
	return obstacles
}

fn find_route_cells(mut input request.RouteContext) []int {
	input.columns = int(math.ceil(input.frame_bounds.width / input.grid)) + 1
	input.rows = int(math.ceil(input.frame_bounds.height / input.grid)) + 1
	node_count := input.columns * input.rows
	if node_count <= 0 || node_count > config.max_route_nodes {
		return []
	}
	input.blocked = []bool{len: node_count}
	for obstacle in input.obstacles {
		mark_route_obstacle(mut input, obstacle)
	}
	start_x := clamp_grid(int(math.round(input.source.x / input.grid)), input.columns - 1)
	start_y := clamp_grid(int(math.round(input.source.y / input.grid)), input.rows - 1)
	target_x := clamp_grid(int(math.round(input.target.x / input.grid)), input.columns - 1)
	target_y := clamp_grid(int(math.round(input.target.y / input.grid)), input.rows - 1)
	input.start = start_y * input.columns + start_x
	input.goal = target_y * input.columns + target_x
	return breadth_first_route(mut input)
}

fn has_matching_route(connections []ast.Node, src string, dst string) bool {
	for connection in connections {
		if connection.attr('kind') == 'route' && endpoint_id(connection.attr('src')) == src
			&& endpoint_id(connection.attr('dst')) == dst {
			return true
		}
	}
	return false
}
