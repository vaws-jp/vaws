module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.common

fn breadth_first_route(mut search request.RouteContext) []int {
	node_count := search.columns * search.rows
	search.previous = []int{len: node_count, init: -2}
	search.queue = [search.start]
	search.previous[search.start] = -1
	mut queue_index := 0
	for queue_index < search.queue.len {
		current := search.queue[queue_index]
		queue_index++
		if current == search.goal {
			break
		}
		enqueue_route_neighbors(current, mut search)
	}
	if search.previous[search.goal] == -2 {
		return []
	}
	return route_cells_from_previous(search.goal, search.previous)
}

fn enqueue_route_neighbors(current int, mut search request.RouteContext) {
	x := current % search.columns
	y := current / search.columns
	for direction in 0 .. 4 {
		mut next_x := x
		mut next_y := y
		match direction {
			0 { next_x++ }
			1 { next_y++ }
			2 { next_x-- }
			else { next_y-- }
		}
		if next_x < 0 || next_x >= search.columns || next_y < 0 || next_y >= search.rows {
			continue
		}
		next := next_y * search.columns + next_x
		if search.previous[next] != -2 || (search.blocked[next] && next != search.goal) {
			continue
		}
		search.previous[next] = current
		search.queue << next
	}
}

fn route_cells_from_previous(goal int, previous []int) []int {
	mut cells := []int{}
	mut cell := goal
	for cell >= 0 {
		cells << cell
		cell = previous[cell]
	}
	for index in 0 .. cells.len / 2 {
		opposite := cells.len - 1 - index
		tmp := cells[index]
		cells[index] = cells[opposite]
		cells[opposite] = tmp
	}
	return cells
}

fn mark_route_obstacle(mut route_grid request.RouteContext, obstacle common.Bounds) {
	clearance := config.default_route_clearance
	min_x := clamp_grid(int(math.floor(math.max(0.0, (obstacle.x - clearance) / route_grid.grid))),
		route_grid.columns - 1)
	max_x := clamp_grid(int(math.floor(math.min(f64(route_grid.columns - 1), (obstacle.x +
		obstacle.width + clearance) / route_grid.grid))), route_grid.columns - 1)
	min_y := clamp_grid(int(math.floor(math.max(0.0, (obstacle.y - clearance) / route_grid.grid))),
		route_grid.rows - 1)
	max_y := clamp_grid(int(math.floor(math.min(f64(route_grid.rows - 1), (obstacle.y +
		obstacle.height + clearance) / route_grid.grid))), route_grid.rows - 1)
	for y in min_y .. max_y + 1 {
		for x in min_x .. max_x + 1 {
			route_grid.blocked[y * route_grid.columns + x] = true
		}
	}
}

fn clamp_grid(value int, maximum int) int {
	return if value < 0 {
		0
	} else if value > maximum {
		maximum
	} else {
		value
	}
}
