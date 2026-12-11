module engine

import internal.config
import internal.entity
import math

fn layout_container_node(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
	padding := container_padding(node)!
	gap := dimension(node.attr('gap'), config.default_layout_gap, 'container gap')!
	layout := container_layout(node)
	mut container_context := context
	container_context.node = node
	container_context.padding = padding
	container_context.gap = gap
	container_context.layout = layout
	if node.tag !in ['container', 'row', 'col'] {
		append_group_op(node, container_context, mut plan)!
	}
	layout_container_children(container_context, mut plan)!
}

fn container_padding(node entity.Node) !f64 {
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
		config.default_container_padding
	} else {
		config.default_group_padding
	}
	return dimension(padding_text, default_node_padding, 'container padding')
}

fn layout_container_children(context entity.LayoutContext, mut plan entity.Plan) ! {
	node := context.node
	header_inside := group_header_overhang(node, context.catalog)
	child_overhang := children_top_overhang(node, context.catalog)!
	top_inset := if header_inside > 0 && child_overhang > 0 {
		header_inside + child_overhang + 6.0
	} else {
		header_inside + context.padding
	}
	mut child_context := context
	child_context.bounds = entity.Bounds{
		x:      context.bounds.x + context.padding
		y:      context.bounds.y + top_inset
		width:  math.max(0.0, context.bounds.width - context.padding * 2)
		height: math.max(0.0, context.bounds.height - top_inset - context.padding)
	}
	child_context.padding = 0
	layout_children(node.children, child_context, mut plan)!
}

fn children_top_overhang(node entity.Node, catalog entity.AssetCatalog) !f64 {
	children := visible_layout_children(node.children)
	if children.len == 0 {
		return 0
	}
	if container_layout(node) in ['horizontal', 'row'] {
		mut max_overhang := 0.0
		for child in children {
			max_overhang = math.max(max_overhang, layout_top_overhang(child, catalog)!)
		}
		return max_overhang
	}
	return layout_top_overhang(children[0], catalog)!
}

fn container_layout(node entity.Node) string {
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

fn append_group_op(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
	logger := config.load().logger()
	group_style := context.catalog.group_styles[node.tag] or {
		logger.debug('IUVECAGO0001', node.tag)
		entity.GroupStyle{
			stroke:     if context.theme == 'dark' { '#667085' } else { '#98A2B3' }
			line_style: 'dashed'
		}
	}
	mut group_icon_data := group_style.icon_data
	if icon := context.catalog.service_icons[node.attr('icon-id')] {
		group_icon_data = icon.data_uri
	}
	plan.ops << entity.DrawOp{
		kind:      'group'
		id:        node.attr('id')
		label:     node.attr('title')
		x:         context.bounds.x
		y:         context.bounds.y
		width:     context.bounds.width
		height:    context.bounds.height
		fill:      safe_color(node.attr('fill'), 'none')
		stroke:    safe_color(node.attr('stroke'), group_style.stroke)
		style:     group_style.line_style
		icon_data: group_icon_data
		font_size: dimension(node.attr('font-size'), config.default_group_font_size, 'group font size')!
		radius:    0
	}
}
