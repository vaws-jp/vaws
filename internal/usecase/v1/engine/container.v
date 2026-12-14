module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_container_node(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
	padding := container_padding(node, context.settings)!
	gap := dimension(node.attr('gap'), context.settings.default_layout_gap, 'container gap',
		context.settings)!
	layout := container_layout(node)
	mut container_context := context
	container_context.node = node
	container_context.padding = padding
	container_context.gap = gap
	container_context.layout = layout
	if node.tag !in ['container', 'row', 'col'] {
		mut step := 0.0
		if node.stacked {
			b := context.bounds
			step = math.min(12.0, math.min(b.width, b.height) / 8)
			container_context.bounds = common.Bounds{
				...b
				width:  b.width - 2 * step
				height: b.height - 2 * step
			}
		}
		append_group_op(node, container_context, step, mut plan)!
	}
	layout_container_children(container_context, mut plan)!
}

fn container_padding(node ast.Node, settings config.Settings) !f64 {
	padding_text := if node.attr('padding') != '' {
		node.attr('padding')
	} else {
		class_spacing(node.attr('class'), 'pa')
	}
	default_node_padding := if node.tag in [
		'container',
		'row',
		'col',
		'generic-group',
		'server-contents',
		'auto-scaling-group',
		'security-group',
	] {
		settings.default_container_padding
	} else {
		settings.default_group_padding
	}
	return dimension(padding_text, default_node_padding, 'container padding', settings)
}

fn layout_container_children(context request.LayoutContext, mut plan common.Plan) ! {
	node := context.node
	header_inside := group_header_overhang(node, context.catalog, context.settings)
	child_overhang := children_top_overhang(node, context.catalog, context.settings)!
	top_inset := if header_inside > 0 && child_overhang > 0 {
		header_inside + child_overhang + 6.0
	} else {
		header_inside + context.padding
	}
	mut child_context := context
	child_context.bounds = common.Bounds{
		x:      context.bounds.x + context.padding
		y:      context.bounds.y + top_inset
		width:  math.max(0.0, context.bounds.width - context.padding * 2)
		height: math.max(0.0, context.bounds.height - top_inset - context.padding)
	}
	child_context.padding = 0
	layout_children(node.children, child_context, mut plan)!
}

fn children_top_overhang(node ast.Node, catalog common.AssetCatalog, settings config.Settings) !f64 {
	children := visible_layout_children(node.children)
	if children.len == 0 {
		return 0
	}
	if container_layout(node) in ['horizontal', 'row'] {
		mut max_overhang := 0.0
		for child in children {
			max_overhang = math.max(max_overhang, layout_top_overhang(child, catalog, settings)!)
		}
		return max_overhang
	}
	return layout_top_overhang(children[0], catalog, settings)!
}

fn container_layout(node ast.Node) string {
	if node.tag == 'row' {
		return 'horizontal'
	}
	if node.tag == 'col' {
		return 'vertical'
	}
	if uses_item_grid_layout(node) {
		return if node.tag == 'server-contents' { 'item-grid-single' } else { 'item-grid' }
	}
	return node.attr('layout')
}

fn append_group_op(node ast.Node, context request.LayoutContext, step f64, mut plan common.Plan) ! {
	logger := config.load().logger()
	group_style := context.catalog.group_styles[node.tag] or {
		logger.debug('IUVECAGO0001', node.tag)
		common.GroupStyle{
			stroke:     if context.theme == 'dark' { '#667085' } else { '#98A2B3' }
			line_style: 'dashed'
		}
	}
	mut group_icon_data := group_style.icon_data
	if icon := context.catalog.service_icons[node.attr('icon-id')] {
		group_icon_data = icon.data_uri
	}
	plan.ops << common.DrawOp{
		kind:       'group'
		id:         node.attr('id')
		label:      node.attr('title')
		x:          context.bounds.x
		y:          context.bounds.y
		width:      context.bounds.width
		height:     context.bounds.height
		stack_step: step
		fill:       safe_color(node.attr('fill'), if node.stacked {
			plan.background
		} else {
			'none'
		})
		stroke:     safe_color(node.attr('stroke'), group_style.stroke)
		style:      group_style.line_style
		icon_data:  group_icon_data
		font_size:  dimension(node.attr('font-size'), context.settings.default_group_font_size,
			'group font size', context.settings)!
		radius:     0
	}
}
