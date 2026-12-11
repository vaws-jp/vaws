module engine

import internal.config
import internal.entity

fn layout_shape_node(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
	plan.ops << shape_draw_op(node, context)!
	layout_ports(node, context, mut plan)!
}

fn shape_draw_op(node entity.Node, context entity.LayoutContext) !entity.DrawOp {
	return entity.DrawOp{
		kind:       shape_kind(node.tag)
		id:         node.attr('id')
		label:      shape_label(node)
		x:          context.bounds.x
		y:          context.bounds.y
		width:      context.bounds.width
		height:     context.bounds.height
		fill:       shape_fill(node, context.theme)
		stroke:     shape_stroke(node, context.theme)
		text_color: shape_text_color(node, context.theme)
		font_size:  dimension(node.attr('font-size'), config.default_shape_font_size,
			'font size')!
		radius:     dimension(node.attr('radius'), config.default_shape_radius, 'corner radius')!
	}
}

fn shape_kind(tag string) string {
	return if tag in ['ellipse', 'circle'] { 'ellipse' } else { 'rect' }
}

fn shape_label(node entity.Node) string {
	return if node.attr('title') != '' {
		node.attr('title')
	} else if node.attr('label') != '' {
		node.attr('label')
	} else if node.attr('name') != '' {
		node.attr('name')
	} else {
		node.text
	}
}

fn shape_fill(node entity.Node, theme string) string {
	return safe_color(node.attr('fill'), if theme == 'dark' { '#1D2939' } else { '#FFFFFF' })
}

fn shape_stroke(node entity.Node, theme string) string {
	return safe_color(node.attr('stroke'), if theme == 'dark' { '#667085' } else { '#475467' })
}

fn shape_text_color(node entity.Node, theme string) string {
	return safe_color(node.attr('color'), if theme == 'dark' { '#F2F4F7' } else { '#101828' })
}
