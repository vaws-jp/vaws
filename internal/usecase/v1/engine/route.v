module engine

import internal.config
import internal.entity
import math

fn orthogonal_route_points(mut request entity.RouteContext) []entity.Point {
	logger := config.load().logger()
	if request.grid <= 0 || request.grid > config.max_route_grid_size {
		logger.debug('IUVERORP0001', 'invalid grid=${request.grid}')
		return simple_route_points(request.source, request.target)
	}
	request.obstacles = route_obstacles(request.ops, request.source_id, request.target_id)
	simple := simple_route_points(request.source, request.target)
	if route_is_clear(simple, request.obstacles) {
		logger.debug('IUVERORP0002', 'clearance check passed')
		return simple
	}
	request.cells = find_route_cells(mut request)
	if request.cells.len == 0 {
		logger.debug('IUVERORP0003', 'grid search found no route')
		return simple
	}
	return route_points_from_cells(request)
}

fn route_obstacles(ops []entity.DrawOp, src string, dst string) []entity.Bounds {
	mut obstacles := []entity.Bounds{}
	for op in ops {
		if op.id == src || op.id == dst || op.endpoint_alias in [src, dst] {
			continue
		}
		if op.kind in ['rect', 'ellipse'] {
			obstacles << entity.Bounds{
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
			obstacles << entity.Bounds{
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

fn find_route_cells(mut request entity.RouteContext) []int {
	request.columns = int(math.ceil(request.frame_bounds.width / request.grid)) + 1
	request.rows = int(math.ceil(request.frame_bounds.height / request.grid)) + 1
	node_count := request.columns * request.rows
	if node_count <= 0 || node_count > config.max_route_nodes {
		return []
	}
	request.blocked = []bool{len: node_count}
	for obstacle in request.obstacles {
		mark_route_obstacle(mut request, obstacle)
	}
	start_x := clamp_grid(int(math.round(request.source.x / request.grid)), request.columns - 1)
	start_y := clamp_grid(int(math.round(request.source.y / request.grid)), request.rows - 1)
	target_x := clamp_grid(int(math.round(request.target.x / request.grid)), request.columns - 1)
	target_y := clamp_grid(int(math.round(request.target.y / request.grid)), request.rows - 1)
	request.start = start_y * request.columns + start_x
	request.goal = target_y * request.columns + target_x
	return breadth_first_route(mut request)
}

fn has_matching_route(connections []entity.Node, src string, dst string) bool {
	for connection in connections {
		if connection.attr('kind') == 'route' && endpoint_id(connection.attr('src')) == src
			&& endpoint_id(connection.attr('dst')) == dst {
			return true
		}
	}
	return false
}
