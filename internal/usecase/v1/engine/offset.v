module engine

import math
import internal.config
import internal.entity.model.common

fn route_is_clear(points []common.Point, obstacles []common.Bounds, settings config.Settings) bool {
	if points.len < 2 {
		return true
	}
	clearance := settings.default_route_clearance
	for index in 0 .. points.len - 1 {
		start := points[index]
		end := points[index + 1]
		for obstacle in obstacles {
			left := obstacle.x - clearance
			right := obstacle.x + obstacle.width + clearance
			top := obstacle.y - clearance
			bottom := obstacle.y + obstacle.height + clearance
			if start.x == end.x {
				if start.x >= left && start.x <= right
					&& math.max(math.min(start.y, end.y), top) <= math.min(math.max(start.y, end.y), bottom) {
					return false
				}
			} else if start.y == end.y {
				if start.y >= top && start.y <= bottom
					&& math.max(math.min(start.x, end.x), left) <= math.min(math.max(start.x, end.x), right) {
					return false
				}
			}
		}
	}
	return true
}

fn offset_route_points(points []common.Point, offset f64) []common.Point {
	if points.len < 2 {
		return points
	}
	shifted := offset_interior_route_points(points, offset)
	first_offset := offset_route_endpoint(points[0], points[1], offset)
	last_offset := offset_route_endpoint(points[points.len - 1], points[points.len - 2],
		offset)
	mut output := []common.Point{}
	append_route_point(mut output, points[0])
	append_route_point(mut output, first_offset)
	for index in 1 .. shifted.len - 1 {
		append_route_point(mut output, shifted[index])
	}
	append_route_point(mut output, last_offset)
	append_route_point(mut output, points[points.len - 1])
	return simplify_route_points(output)
}

fn offset_interior_route_points(points []common.Point, offset f64) []common.Point {
	mut shifted := []common.Point{}
	for index, point in points {
		if index == 0 || index == points.len - 1 {
			shifted << point
			continue
		}
		previous := points[index - 1]
		next := points[index + 1]
		has_vertical := previous.x == point.x || next.x == point.x
		has_horizontal := previous.y == point.y || next.y == point.y
		shifted << common.Point{
			x: point.x + if has_vertical { offset } else { 0 }
			y: point.y + if has_horizontal { offset } else { 0 }
		}
	}
	return shifted
}

fn offset_route_endpoint(point common.Point, neighbor common.Point, offset f64) common.Point {
	if point.y == neighbor.y {
		return common.Point{
			x: point.x
			y: point.y + offset
		}
	}
	return common.Point{
		x: point.x + offset
		y: point.y
	}
}
