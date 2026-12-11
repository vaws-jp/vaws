module engine

import internal.config
import internal.entity
import math

fn layout_ports(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
	port_counts := port_counts_by_side(node.children)
	mut port_indexes := map[string]int{}
	for port in node.children {
		if port.tag != 'port' {
			continue
		}
		side := if port.attr('side') in ['', 'auto'] { 'right' } else { port.attr('side') }
		port_index := port_indexes[side] or { 0 }
		port_indexes[side] = port_index + 1
		default_anchor := f64(port_index + 1) / f64(port_counts[side] + 1)
		mut port_ctx := context
		port_ctx.node = port
		plan.ops << port_draw_op(port_ctx, side, default_anchor)!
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

fn port_draw_op(ctx entity.LayoutContext, side string, default_anchor f64) !entity.DrawOp {
	port := ctx.node
	port_id := required_port_id(port)!
	port_title := port.attr('title')
	anchor := if port.attr('anchor') != '' {
		math.min(1.0, dimension(port.attr('anchor'), config.default_port_anchor, 'port anchor')!)
	} else {
		default_anchor
	}
	box := port_bounds(ctx.bounds, port, side, anchor)!
	return entity.DrawOp{
		kind:       'port'
		id:         port_id
		label:      port_title
		x:          box.x
		y:          box.y
		width:      box.width
		height:     box.height
		fill:       safe_color(port.attr('fill'), if ctx.theme == 'dark' {
			'#344054'
		} else {
			'#FFFFFF'
		})
		stroke:     safe_color(port.attr('stroke'), if ctx.theme == 'dark' {
			'#D0D5DD'
		} else {
			'#475467'
		})
		text_color: if ctx.theme == 'dark' { '#F2F4F7' } else { '#101828' }
		font_size:  dimension(port.attr('font-size'), config.default_port_font_size, 'port font size')!
		radius:     math.min(box.width, box.height) / 2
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

fn port_bounds(parent entity.Bounds, port entity.Node, side string, anchor f64) !entity.Bounds {
	port_width, port_height := port_dimensions(port)!
	anchor_point := port_anchor_point(parent, side, anchor)!
	port_x := match side {
		'left' { parent.x }
		'right' { parent.x + parent.width - port_width }
		else { anchor_point.x - port_width / 2 }
	}
	port_y := match side {
		'top' { parent.y }
		'bottom' { parent.y + parent.height - port_height }
		else { anchor_point.y - port_height / 2 }
	}
	return entity.Bounds{
		x:      port_x
		y:      port_y
		width:  port_width
		height: port_height
	}
}

fn port_anchor_point(bounds entity.Bounds, side string, anchor f64) !entity.Point {
	return match side {
		'right' {
			entity.Point{
				x: bounds.x + bounds.width
				y: bounds.y + bounds.height * anchor
			}
		}
		'left' {
			entity.Point{
				x: bounds.x
				y: bounds.y + bounds.height * anchor
			}
		}
		'top' {
			entity.Point{
				x: bounds.x + bounds.width * anchor
				y: bounds.y
			}
		}
		'bottom' {
			entity.Point{
				x: bounds.x + bounds.width * anchor
				y: bounds.y + bounds.height
			}
		}
		else {
			error('unsupported port side `${side}`')
		}
	}
}
