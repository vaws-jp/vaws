module engine

import internal.config
import internal.entity
import math

fn orthogonal_route_points(source entity.Point, target entity.Point, ops []entity.DrawOp, src string,
	dst string, frame_width f64, frame_height f64, grid f64) []entity.Point {
	logger := config.load().logger()
	if grid <= 0 || grid > config.max_route_grid_size {
		logger.debug('IUVERORP0001', 'invalid grid=${grid}')
		return simple_route_points(source, target)
	}
	obstacles := route_obstacles(ops, src, dst)
	simple := simple_route_points(source, target)
	if route_is_clear(simple, obstacles) {
		logger.debug('IUVERORP0002', 'clearance check passed')
		return simple
	}
	cells := find_route_cells(source, target, frame_width, frame_height, obstacles, grid)
	if cells.len == 0 {
		logger.debug('IUVERORP0003', 'grid search found no route')
		return simple
	}
	return route_points_from_cells(source, target, cells, grid,
		int(math.ceil(frame_width / grid)) + 1)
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

fn find_route_cells(source entity.Point, target entity.Point, frame_width f64, frame_height f64,
	obstacles []entity.Bounds, grid f64) []int {
	columns := int(math.ceil(frame_width / grid)) + 1
	rows := int(math.ceil(frame_height / grid)) + 1
	node_count := columns * rows
	if node_count <= 0 || node_count > config.max_route_nodes {
		return []
	}
	mut blocked := []bool{len: node_count}
	for obstacle in obstacles {
		mark_route_obstacle(mut blocked, columns, rows, obstacle, grid)
	}
	start_x := clamp_grid(int(math.round(source.x / grid)), columns - 1)
	start_y := clamp_grid(int(math.round(source.y / grid)), rows - 1)
	target_x := clamp_grid(int(math.round(target.x / grid)), columns - 1)
	target_y := clamp_grid(int(math.round(target.y / grid)), rows - 1)
	start := start_y * columns + start_x
	goal := target_y * columns + target_x
	return breadth_first_route(start, goal, columns, rows, blocked)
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
