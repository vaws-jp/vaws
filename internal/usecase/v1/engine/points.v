module engine

import internal.entity
import math

fn route_points_from_cells(request entity.RouteContext) []entity.Point {
	mut raw_points := []entity.Point{}
	append_route_point(mut raw_points, entity.Point{
		x: request.source.x
		y: request.source.y
	})
	start_grid := route_grid_point(request.cells[0], request.columns, request.grid)
	append_grid_route_start(mut raw_points, request.source, start_grid)
	for route_cell in request.cells {
		append_route_point(mut raw_points, route_grid_point(route_cell, request.columns,
			request.grid))
	}
	target_grid := route_grid_point(request.cells[request.cells.len - 1], request.columns,
		request.grid)
	append_grid_route_end(mut raw_points, target_grid, request.target)
	append_route_point(mut raw_points, entity.Point{
		x: request.target.x
		y: request.target.y
	})
	return simplify_route_points(raw_points)
}

fn route_grid_point(cell int, columns int, grid f64) entity.Point {
	return entity.Point{
		x: f64(cell % columns) * grid
		y: f64(cell / columns) * grid
	}
}

fn append_grid_route_start(mut points []entity.Point, source entity.Point, start_grid entity.Point) {
	if source.x != start_grid.x && source.y != start_grid.y {
		append_route_point(mut points, entity.Point{
			x: start_grid.x
			y: source.y
		})
	}
	append_route_point(mut points, start_grid)
}

fn append_grid_route_end(mut points []entity.Point, target_grid entity.Point, target entity.Point) {
	if target_grid.x != target.x && target_grid.y != target.y {
		append_route_point(mut points, entity.Point{
			x: target_grid.x
			y: target.y
		})
	}
}

fn append_route_point(mut points []entity.Point, point entity.Point) {
	if points.len == 0 || points[points.len - 1].x != point.x || points[points.len - 1].y != point.y {
		points << point
	}
}

fn simplify_route_points(points []entity.Point) []entity.Point {
	mut simplified := []entity.Point{}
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

fn simple_route_points(source entity.Point, target entity.Point) []entity.Point {
	if source.x == target.x || source.y == target.y {
		return [source, target]
	}
	if math.abs(target.x - source.x) >= math.abs(target.y - source.y) {
		return horizontal_midpoint_route(source, target)
	}
	return vertical_midpoint_route(source, target)
}

fn horizontal_midpoint_route(source entity.Point, target entity.Point) []entity.Point {
	middle_x := (source.x + target.x) / 2
	return [
		source,
		entity.Point{
			x: middle_x
			y: source.y
		},
		entity.Point{
			x: middle_x
			y: target.y
		},
		target,
	]
}

fn vertical_midpoint_route(source entity.Point, target entity.Point) []entity.Point {
	middle_y := (source.y + target.y) / 2
	return [
		source,
		entity.Point{
			x: source.x
			y: middle_y
		},
		entity.Point{
			x: target.x
			y: middle_y
		},
		target,
	]
}
