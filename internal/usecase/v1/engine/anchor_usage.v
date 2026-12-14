module engine

import internal.entity.model.common
import internal.config

fn allocate_connection_anchor_points(
	endpoint_id string,
	box common.Bounds,
	points_per_side int,
	side string,
	preferred_position f64,
	anchor_reference string,
	fixed_side bool,
	pin_preferred bool,
	count int,
	reserved_points []int,
	settings config.Settings,
	mut used_points map[string][]int
) ![]string {
	side_filter := if fixed_side { side } else { '' }
	preferred := point_on_bounds(box, side, preferred_position)!
	preferred_index := connection_anchor_index(side, preferred_position, points_per_side,
		settings)
	mut candidates := []int{}
	for index in 0 .. points_per_side * 4 {
		if side_filter != '' && connection_anchor_side(index, points_per_side) != side_filter {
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
		references << connection_anchor_reference(preferred_index, points_per_side)
	}
	for _ in selected.len .. count {
		mut nearest := -1
		mut nearest_distance := 1e100
		for candidate in available {
			if candidate in selected {
				continue
			}
			candidate_point := connection_anchor_point(box, candidate, points_per_side,
				settings)!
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
		references << connection_anchor_reference(nearest, points_per_side)
	}

	mut updated_used := used.clone()
	updated_used << selected
	used_points[endpoint_id] = updated_used
	return references
}

fn connection_anchor_side(index int, points_per_side int) string {
	return match index / points_per_side {
		0 { 'top' }
		1 { 'right' }
		2 { 'bottom' }
		else { 'left' }
	}
}

fn connection_anchor_index(side string, position f64, points_per_side int,
	settings config.Settings) int {
	mut side_index := 0
	for name in ['top', 'right', 'bottom', 'left'] {
		if name == side {
			break
		}
		side_index++
	}
	mut nearest_slot := 0
	mut nearest_distance := 2.0
	for slot in 0 .. points_per_side {
		candidate := connection_anchor_slot_position(slot, points_per_side, settings)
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
	return side_index * points_per_side + nearest_slot
}

fn connection_anchor_slot_position(slot int, points_per_side int, settings config.Settings) f64 {
	if points_per_side == settings.default_connection_anchor_points_per_side {
		return anchor_position('${slot + 1}', settings.default_connection_anchor_points_per_side) or { 0.5 }
	}
	return f64(slot + 1) / f64(points_per_side + 1)
}

fn connection_anchor_point(box common.Bounds, index int, points_per_side int,
	settings config.Settings) !common.Point {
	side := connection_anchor_side(index, points_per_side)
	position := connection_anchor_slot_position(index % points_per_side, points_per_side,
		settings)
	return point_on_bounds(box, side, position)
}

fn connection_anchor_reference(index int, points_per_side int) string {
	return '${connection_anchor_side(index, points_per_side)}-${index % points_per_side + 1}'
}
