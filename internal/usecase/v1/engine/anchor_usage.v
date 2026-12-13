module engine

import internal.entity.model.common

const connection_anchor_slot_count = 5
const connection_anchor_point_count = 20

fn allocate_connection_anchor_points(
	endpoint_id string,
	box common.Bounds,
	side string,
	preferred_position f64,
	anchor_reference string,
	fixed_side bool,
	pin_preferred bool,
	count int,
	reserved_points []int,
	mut used_points map[string][]int
) ![]string {
	side_filter := if fixed_side { side } else { '' }
	preferred := point_on_bounds(box, side, preferred_position)!
	preferred_index := connection_anchor_index(side, preferred_position)
	mut candidates := []int{}
	for index in 0 .. connection_anchor_point_count {
		if side_filter != '' && connection_anchor_side(index) != side_filter {
			continue
		}
		if index in reserved_points && (!pin_preferred || index != preferred_index) {
			continue
		}
		candidates << index
	}

	used := used_points[endpoint_id] or { []int{} }
	mut available := []int{}
	for candidate in candidates {
		if candidate !in used {
			available << candidate
		}
	}
	if count > available.len {
		return error('connection endpoint `${endpoint_id}` needs ${count} distinct anchor points, but only ${available.len} are available')
	}

	mut selected := []int{}
	mut references := []string{}
	if pin_preferred {
		if preferred_index !in available {
			return error('connection endpoint `${endpoint_id}` anchor `${anchor_reference}` is already in use')
		}
		selected << preferred_index
		references << anchor_reference
	}
	for _ in selected.len .. count {
		mut nearest := -1
		mut nearest_distance := 1e100
		for candidate in available {
			if candidate in selected {
				continue
			}
			candidate_point := connection_anchor_point(box, candidate)!
			delta_x := candidate_point.x - preferred.x
			delta_y := candidate_point.y - preferred.y
			distance := delta_x * delta_x + delta_y * delta_y
			if distance < nearest_distance || (distance == nearest_distance && candidate < nearest) {
				nearest = candidate
				nearest_distance = distance
			}
		}
		if nearest < 0 {
			return error('connection endpoint `${endpoint_id}` has no unused anchor points')
		}
		selected << nearest
		references << connection_anchor_reference(nearest)
	}

	mut updated_used := used.clone()
	updated_used << selected
	used_points[endpoint_id] = updated_used
	return references
}

fn connection_anchor_side(index int) string {
	return match index / connection_anchor_slot_count {
		0 { 'top' }
		1 { 'right' }
		2 { 'bottom' }
		else { 'left' }
	}
}

fn connection_anchor_index(side string, position f64) int {
	mut side_index := 0
	for name in ['top', 'right', 'bottom', 'left'] {
		if name == side {
			break
		}
		side_index++
	}
	mut nearest_slot := 0
	mut nearest_distance := 2.0
	for slot in 0 .. connection_anchor_slot_count {
		candidate := anchor_position('${slot + 1}') or { 0.5 }
		distance := if position >= candidate {
			position - candidate
		} else {
			candidate -
				position
		}
		if distance < nearest_distance {
			nearest_slot = slot
			nearest_distance = distance
		}
	}
	return side_index * connection_anchor_slot_count + nearest_slot
}

fn connection_anchor_point(box common.Bounds, index int) !common.Point {
	side := connection_anchor_side(index)
	position := anchor_position('${index % connection_anchor_slot_count + 1}')!
	return point_on_bounds(box, side, position)
}

fn connection_anchor_reference(index int) string {
	return '${connection_anchor_side(index)}-${index % connection_anchor_slot_count + 1}'
}
