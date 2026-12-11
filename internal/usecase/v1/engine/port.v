module engine

import internal.config
import internal.entity
import math

fn layout_ports(node entity.Node, x f64, y f64, width f64, height f64, theme string,
	mut plan entity.Plan) ! {
	port_counts := port_counts_by_side(node.children)
	mut port_indexes := map[string]int{}
	for port in node.children {
		if port.tag == 'port' {
			append_port_op(port, port_counts, mut port_indexes, x, y, width, height, theme, mut
				plan)!
		}
	}
}

fn port_counts_by_side(children []entity.Node) map[string]int {
	mut counts := map[string]int{}
	for port in children {
		if port.tag == 'port' {
			side := if port.attr('side') in ['', 'auto'] { 'right' } else { port.attr('side') }
			counts[side]++
		}
	}
	return counts
}

fn append_port_op(port entity.Node, port_counts map[string]int, mut port_indexes map[string]int,
	x f64, y f64, width f64, height f64, theme string, mut plan entity.Plan) ! {
	plan.ops << port_draw_op(port, port_counts, mut port_indexes, x, y, width, height,
		theme)!
}

fn port_draw_op(port entity.Node, port_counts map[string]int, mut port_indexes map[string]int,
	x f64, y f64, width f64, height f64, theme string) !entity.DrawOp {
	port_id := required_port_id(port)!
	port_width, port_height := port_dimensions(port)!
	port_title := port.attr('title')
	side, anchor := port_side_anchor(port, port_counts, mut port_indexes)!
	position := port_top_left(x, y, width, height, port_width, port_height, anchor, side)!
	return entity.DrawOp{
		kind:       'port'
		id:         port_id
		label:      port_title
		x:          position.x
		y:          position.y
		width:      port_width
		height:     port_height
		fill:       safe_color(port.attr('fill'), if theme == 'dark' { '#344054' } else { '#FFFFFF' })
		stroke:     safe_color(port.attr('stroke'), if theme == 'dark' {
			'#D0D5DD'
		} else {
			'#475467'
		})
		text_color: if theme == 'dark' { '#F2F4F7' } else { '#101828' }
		font_size:  dimension(port.attr('font-size'), config.default_port_font_size, 'port font size')!
		radius:     math.min(port_width, port_height) / 2
	}
}

fn required_port_id(port entity.Node) !string {
	port_id := port.attr('id')
	if port_id == '' {
		return error('port id must not be empty')
	}
	return port_id
}

fn port_dimensions(port entity.Node) !(f64, f64) {
	port_size := dimension(port.attr('size'), config.default_port_size, 'port size')!
	port_title := port.attr('title')
	default_port_width := if port_title != '' {
		if port.attr('side') in ['left', 'right'] {
			config.default_labeled_port_width_horizontal
		} else {
			config.default_labeled_port_width_vertical
		}
	} else {
		port_size
	}
	port_width := dimension(port.attr('width'), default_port_width, 'port width')!
	port_height := dimension(port.attr('height'), if port_title != '' {
		config.default_labeled_port_height
	} else {
		port_size
	}, 'port height')!
	return port_width, port_height
}

fn port_side_anchor(port entity.Node, port_counts map[string]int,
	mut port_indexes map[string]int) !(string, f64) {
	raw_side := port.attr('side')
	side := if raw_side in ['', 'auto'] { 'right' } else { raw_side }
	port_index := port_indexes[side] or { 0 }
	port_indexes[side] = port_index + 1
	anchor := if port.attr('anchor') != '' {
		math.min(1.0, dimension(port.attr('anchor'), config.default_port_anchor, 'port anchor')!)
	} else {
		f64(port_index + 1) / f64(port_counts[side] + 1)
	}
	return side, anchor
}

fn port_top_left(x f64, y f64, width f64, height f64, port_width f64, port_height f64,
	anchor f64, side string) !entity.Point {
	anchor_point := port_anchor_point(x, y, width, height, anchor, side)!
	port_x := match side {
		'left' { x }
		'right' { x + width - port_width }
		else { anchor_point.x - port_width / 2 }
	}
	port_y := match side {
		'top' { y }
		'bottom' { y + height - port_height }
		else { anchor_point.y - port_height / 2 }
	}
	return entity.Point{
		x: port_x
		y: port_y
	}
}

fn port_anchor_point(x f64, y f64, width f64, height f64, anchor f64,
	side string) !entity.Point {
	return match side {
		'right' {
			entity.Point{
				x: x + width
				y: y + height * anchor
			}
		}
		'left' {
			entity.Point{
				x: x
				y: y + height * anchor
			}
		}
		'top' {
			entity.Point{
				x: x + width * anchor
				y: y
			}
		}
		'bottom' {
			entity.Point{
				x: x + width * anchor
				y: y + height
			}
		}
		else {
			error('unsupported port side `${side}`')
		}
	}
}
