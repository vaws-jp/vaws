module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_ports(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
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
		first_op := plan.ops.len
		plan.ops << port_draw_op(port_ctx, side, default_anchor)!
		apply_element_display(port, first_op, mut plan)!
	}
}

fn port_counts_by_side(children []ast.Node) map[string]int {
	mut counts := map[string]int{}
	for port in children {
		if port.tag == 'port' {
			side := if port.attr('side') in ['', 'auto'] { 'right' } else { port.attr('side') }
			counts[side]++
		}
	}
	return counts
}

fn port_draw_op(ctx request.LayoutContext, side string, default_anchor f64) !common.DrawOp {
	port := ctx.node
	port_id := required_port_id(port)!
	port_title := port.attr('title')
	anchor := if port.attr('anchor') != '' {
		math.min(1.0, dimension(port.attr('anchor'), ctx.settings.default_port_anchor, 'port anchor',
			ctx.settings)!)
	} else {
		default_anchor
	}
	box := port_bounds(ctx.bounds, port, side, anchor, ctx.settings)!
	return common.DrawOp{
		kind:       'port'
		id:         port_id
		label:      port_title
		x:          box.x
		y:          box.y
		width:      box.width
		height:     box.height
		fill:       safe_color(port.attr('fill'), 'none')
		stroke:     safe_color(port.attr('stroke'), if ctx.theme == 'dark' {
			'#D0D5DD'
		} else {
			'#475467'
		})
		text_color: if ctx.theme == 'dark' { '#F2F4F7' } else { '#101828' }
		font_size:  dimension(port.attr('font-size'), ctx.settings.default_port_font_size,
			'port font size', ctx.settings)!
		radius:     0
	}
}

fn required_port_id(port ast.Node) !string {
	port_id := port.attr('id')
	if port_id == '' {
		return error('port id must not be empty')
	}
	return port_id
}

fn port_dimensions(port ast.Node, settings config.Settings) !(f64, f64) {
	port_size := dimension(port.attr('size'), settings.default_port_size, 'port size', settings)!
	port_title := port.attr('title')
	default_port_width := if port_title != '' {
		if port.attr('side') in ['left', 'right'] {
			settings.default_labeled_port_width_horizontal
		} else {
			settings.default_labeled_port_width_vertical
		}
	} else {
		port_size
	}
	port_width := dimension(port.attr('width'), default_port_width, 'port width', settings)!
	port_height := dimension(port.attr('height'), if port_title != '' {
		settings.default_labeled_port_height
	} else {
		port_size
	}, 'port height', settings)!
	return port_width, port_height
}

fn port_bounds(parent common.Bounds, port ast.Node, side string, anchor f64,
	settings config.Settings) !common.Bounds {
	port_width, port_height := port_dimensions(port, settings)!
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
	return common.Bounds{
		x:      port_x
		y:      port_y
		width:  port_width
		height: port_height
	}
}

fn port_anchor_point(bounds common.Bounds, side string, anchor f64) !common.Point {
	return match side {
		'right' {
			common.Point{
				x: bounds.x + bounds.width
				y: bounds.y + bounds.height * anchor
			}
		}
		'left' {
			common.Point{
				x: bounds.x
				y: bounds.y + bounds.height * anchor
			}
		}
		'top' {
			common.Point{
				x: bounds.x + bounds.width * anchor
				y: bounds.y
			}
		}
		'bottom' {
			common.Point{
				x: bounds.x + bounds.width * anchor
				y: bounds.y + bounds.height
			}
		}
		else {
			error('unsupported port side `${side}`')
		}
	}
}
