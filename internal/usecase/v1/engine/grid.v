module engine

import internal.entity
import internal.config
import math

fn breadth_first_route(start int, goal int, columns int, rows int, blocked []bool) []int {
	node_count := columns * rows
	mut previous := []int{len: node_count, init: -2}
	mut queue := []int{}
	queue << start
	previous[start] = -1
	mut queue_index := 0
	for queue_index < queue.len {
		current := queue[queue_index]
		queue_index++
		if current == goal {
			break
		}
		enqueue_route_neighbors(current, goal, columns, rows, blocked, mut previous, mut
			queue)
	}
	if previous[goal] == -2 {
		return []
	}
	return route_cells_from_previous(goal, previous)
}

fn enqueue_route_neighbors(current int, goal int, columns int, rows int, blocked []bool,
	mut previous []int, mut queue []int) {
	x := current % columns
	y := current / columns
	for direction in 0 .. 4 {
		mut next_x := x
		mut next_y := y
		match direction {
			0 { next_x++ }
			1 { next_y++ }
			2 { next_x-- }
			else { next_y-- }
		}
		if next_x < 0 || next_x >= columns || next_y < 0 || next_y >= rows {
			continue
		}
		next := next_y * columns + next_x
		if previous[next] != -2 || (blocked[next] && next != goal) {
			continue
		}
		previous[next] = current
		queue << next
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

fn mark_route_obstacle(mut blocked []bool, columns int, rows int, obstacle entity.Bounds, grid f64) {
	clearance := config.default_route_clearance
	min_x := clamp_grid(int(math.floor(math.max(0.0, (obstacle.x - clearance) / grid))),
		columns - 1)
	max_x := clamp_grid(int(math.floor(math.min(f64(columns - 1), (obstacle.x + obstacle.width +
		clearance) / grid))), columns - 1)
	min_y := clamp_grid(int(math.floor(math.max(0.0, (obstacle.y - clearance) / grid))),
		rows - 1)
	max_y := clamp_grid(int(math.floor(math.min(f64(rows - 1), (obstacle.y + obstacle.height +
		clearance) / grid))), rows - 1)
	for y in min_y .. max_y + 1 {
		for x in min_x .. max_x + 1 {
			blocked[y * columns + x] = true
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
