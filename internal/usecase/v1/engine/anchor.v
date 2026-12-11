module engine

import internal.config
import internal.entity
import math
import strconv

fn connection_point(box entity.Bounds, requested_side string, anchor_text string, other entity.Point) !entity.Point {
	side := resolve_connection_side(box, requested_side, anchor_text, other)!
	anchor := connection_anchor_position(anchor_text)!
	return point_on_bounds(box, side, anchor)
}

fn resolve_connection_side(box entity.Bounds, requested_side string, anchor_text string,
	other entity.Point) !string {
	logger := config.load().logger()
	mut side := requested_side
	if anchor_text != '' {
		if anchor_text.contains('-') {
			parts := anchor_text.split('-')
			if parts.len != 2 || parts[0] !in ['left', 'right', 'top', 'bottom'] {
				return error('connection anchor must use side-1 through side-5')
			}
			if side != '' && side != 'auto' && side != parts[0] {
				return error('connection side conflicts with anchor `${anchor_text}`')
			}
			side = parts[0]
		}
	}
	center := entity.Point{
		x: box.x + box.width / 2
		y: box.y + box.height / 2
	}
	if side == '' || side == 'auto' {
		if math.abs(other.x - center.x) >= math.abs(other.y - center.y) {
			side = if other.x >= center.x { 'right' } else { 'left' }
		} else {
			side = if other.y >= center.y { 'bottom' } else { 'top' }
		}
		logger.debug('IUVEARCS0001', side)
	}
	return side
}

fn connection_anchor_position(anchor_text string) !f64 {
	if anchor_text == '' {
		return 0.5
	}
	if anchor_text.contains('-') {
		parts := anchor_text.split('-')
		return anchor_position(parts[1])
	}
	return anchor_position(anchor_text)
}

fn point_on_bounds(box entity.Bounds, side string, anchor f64) !entity.Point {
	return match side {
		'left' {
			entity.Point{
				x: box.x
				y: box.y + box.height * anchor
			}
		}
		'right' {
			entity.Point{
				x: box.x + box.width
				y: box.y + box.height * anchor
			}
		}
		'top' {
			entity.Point{
				x: box.x + box.width * anchor
				y: box.y
			}
		}
		'bottom' {
			entity.Point{
				x: box.x + box.width * anchor
				y: box.y + box.height
			}
		}
		else {
			error('unsupported connection side `${side}`')
		}
	}
}

fn anchor_position(value string) !f64 {
	match value {
		'start' { return 0.1 }
		'near' { return 0.3 }
		'center' { return 0.5 }
		'far' { return 0.7 }
		'end' { return 0.9 }
		else {}
	}
	if value in ['1', '2', '3', '4', '5'] {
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
