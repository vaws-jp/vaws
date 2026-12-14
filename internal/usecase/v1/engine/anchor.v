module engine

import internal.config
import math
import strconv
import internal.entity.model.common

fn connection_point(
	box common.Bounds,
	side string,
	anchor string,
	other common.Point,
	points_per_side int,
	settings config.Settings
) !common.Point {
	resolved_side := resolve_connection_side(box, side, anchor, other)!
	pos := connection_anchor_position_for_count(anchor, points_per_side, settings)!
	return point_on_bounds(box, resolved_side, pos)
}

fn resolve_connection_side(box common.Bounds, side string, anchor string, other common.Point) !string {
	logger := config.load().logger()
	mut resolved := side
	if anchor != '' {
		if anchor.contains('-') {
			parts := anchor.split('-')
			if parts.len != 2 || parts[0] !in ['left', 'right', 'top', 'bottom'] {
				return error('connection anchor must use side-position')
			}
			if resolved != '' && resolved != 'auto' && resolved != parts[0] {
				return error('connection side conflicts with anchor `${anchor}`')
			}
			resolved = parts[0]
		}
	}
	center := common.Point{
		x: box.x + box.width / 2
		y: box.y + box.height / 2
	}
	if resolved == '' || resolved == 'auto' {
		if math.abs(other.x - center.x) >= math.abs(other.y - center.y) {
			resolved = if other.x >= center.x { 'right' } else { 'left' }
		} else {
			resolved = if other.y >= center.y { 'bottom' } else { 'top' }
		}
		logger.debug('IUVEARCS0001', resolved)
	}
	return resolved
}

fn connection_anchor_position_for_count(anchor_text string, points_per_side int,
	settings config.Settings) !f64 {
	if anchor_text == '' {
		return 0.5
	}
	mut position := anchor_text
	if anchor_text.contains('-') {
		parts := anchor_text.split('-')
		if parts.len != 2 || parts[0] !in ['left', 'right', 'top', 'bottom'] {
			return error('connection anchor must use side-position')
		}
		position = parts[1]
	}
	if position in ['start', 'near', 'center', 'far', 'end'] {
		return anchor_position(position, settings.default_connection_anchor_points_per_side)
	}
	parsed := strconv.atof64(position, strconv.AtoF64Param{}) or {
		return error('connection anchor must be a slot or a number between 0 and 1')
	}
	if !math.is_finite(parsed) {
		return error('connection anchor must be finite')
	}
	if parsed >= 1 && parsed <= points_per_side && parsed == math.floor(parsed) {
		if points_per_side == settings.default_connection_anchor_points_per_side {
			return anchor_position('${int(parsed)}', settings.default_connection_anchor_points_per_side)
		}
		return parsed / f64(points_per_side + 1)
	}
	if parsed < 0 || parsed > 1 {
		return error('connection anchor must be a slot or a number between 0 and 1')
	}
	return parsed
}

fn point_on_bounds(box common.Bounds, side string, anchor f64) !common.Point {
	return match side {
		'left' {
			common.Point{
				x: box.x
				y: box.y + box.height * anchor
			}
		}
		'right' {
			common.Point{
				x: box.x + box.width
				y: box.y + box.height * anchor
			}
		}
		'top' {
			common.Point{
				x: box.x + box.width * anchor
				y: box.y
			}
		}
		'bottom' {
			common.Point{
				x: box.x + box.width * anchor
				y: box.y + box.height
			}
		}
		else {
			error('unsupported connection side `${side}`')
		}
	}
}

fn anchor_position(value string, default_points_per_side int) !f64 {
	match value {
		'start' { return 0.1 }
		'near' { return 0.3 }
		'center' { return 0.5 }
		'far' { return 0.7 }
		'end' { return 0.9 }
		else {}
	}
	if slot := strconv.atoi(value) {
		if slot < 1 || slot > default_points_per_side {
			return error('connection anchor must be a slot or a number between 0 and 1')
		}
		if default_points_per_side != 5 {
			return f64(slot) / f64(default_points_per_side + 1)
		}
		return match value {
			'1' { 0.1 }
			'2' { 0.3 }
			'3' { 0.5 }
			'4' { 0.7 }
			else { 0.9 }
		}
	}
	parsed := strconv.atof64(value) or {
		return error('connection anchor must be a slot or a number between 0 and 1')
	}
	if parsed < 0 || parsed > 1 {
		return error('connection anchor must be between 0 and 1')
	}
	return parsed
}
