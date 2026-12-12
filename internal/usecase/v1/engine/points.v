module engine

import math
import internal.entity.request
import internal.entity.model.common

fn route_points_from_cells(input request.RouteContext) []common.Point {
	mut raw_points := []common.Point{}
	append_route_point(mut raw_points, common.Point{
		x: input.source.x
		y: input.source.y
	})
	start_grid := route_grid_point(input.cells[0], input.columns, input.grid)
	append_grid_route_start(mut raw_points, input.source, start_grid)
	for route_cell in input.cells {
		append_route_point(mut raw_points, route_grid_point(route_cell, input.columns,
			input.grid))
	}
	target_grid := route_grid_point(input.cells[input.cells.len - 1], input.columns,
		input.grid)
	append_grid_route_end(mut raw_points, target_grid, input.target)
	append_route_point(mut raw_points, common.Point{
		x: input.target.x
		y: input.target.y
	})
	return simplify_route_points(raw_points)
}

fn route_grid_point(cell int, columns int, grid f64) common.Point {
	return common.Point{
		x: f64(cell % columns) * grid
		y: f64(cell / columns) * grid
	}
}

fn append_grid_route_start(mut points []common.Point, source common.Point, start_grid common.Point) {
	if source.x != start_grid.x && source.y != start_grid.y {
		append_route_point(mut points, common.Point{
			x: start_grid.x
			y: source.y
		})
	}
	append_route_point(mut points, start_grid)
}

fn append_grid_route_end(mut points []common.Point, target_grid common.Point, target common.Point) {
	if target_grid.x != target.x && target_grid.y != target.y {
		append_route_point(mut points, common.Point{
			x: target_grid.x
			y: target.y
		})
	}
}

fn append_route_point(mut points []common.Point, point common.Point) {
	if points.len == 0 || points[points.len - 1].x != point.x || points[points.len - 1].y != point.y {
		points << point
	}
}

fn simplify_route_points(points []common.Point) []common.Point {
	mut simplified := []common.Point{}
	for point in points {
		if simplified.len >= 2 {
			before := simplified[simplified.len - 2]
			last := simplified[simplified.len - 1]
			if (before.x == last.x && last.x == point.x)
				|| (before.y == last.y && last.y == point.y) {
				simplified[simplified.len - 1] = point
				continue
			}
		}
		append_route_point(mut simplified, point)
	}
	return simplified
}

fn simple_route_points(source common.Point, target common.Point) []common.Point {
	if source.x == target.x || source.y == target.y {
		return [source, target]
	}
	if math.abs(target.x - source.x) >= math.abs(target.y - source.y) {
		return horizontal_midpoint_route(source, target)
	}
	return vertical_midpoint_route(source, target)
}

fn horizontal_midpoint_route(source common.Point, target common.Point) []common.Point {
	middle_x := (source.x + target.x) / 2
	return [
		source,
		common.Point{
			x: middle_x
			y: source.y
		},
		common.Point{
			x: middle_x
			y: target.y
		},
		target,
	]
}

fn vertical_midpoint_route(source common.Point, target common.Point) []common.Point {
	middle_y := (source.y + target.y) / 2
	return [
		source,
		common.Point{
			x: source.x
			y: middle_y
		},
		common.Point{
			x: target.x
			y: middle_y
		},
		target,
	]
}
