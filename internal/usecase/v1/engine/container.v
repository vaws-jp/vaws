module engine

import internal.config
import internal.entity
import math

fn layout_container_node(node entity.Node, x f64, y f64, width f64, height f64, theme string,
	catalog entity.AssetCatalog, mut plan entity.Plan, item_size f64, depth int) ! {
	padding := container_padding(node)!
	gap := dimension(node.attr('gap'), config.default_layout_gap, 'container gap')!
	layout := container_layout(node)
	if node.tag !in ['container', 'row', 'col'] {
		append_group_op(node, x, y, width, height, theme, catalog, mut plan)!
	}
	layout_container_children(node, x, y, width, height, padding, gap, layout, theme,
		catalog, item_size, mut plan, depth)!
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

fn layout_container_children(node entity.Node, x f64, y f64, width f64, height f64,
	padding f64, gap f64, layout string, theme string, catalog entity.AssetCatalog,
	item_size f64, mut plan entity.Plan, depth int) ! {
	header_space := if node.attr('title') != '' {
		config.default_container_header_height
	} else {
		0.0
	}
	layout_children(node.children, x + padding, y + padding + header_space, math.max(0.0,
		width - padding * 2), math.max(0.0, height - padding * 2 - header_space), layout,
		gap, theme, catalog, item_size, mut plan, depth)!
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

fn append_group_op(node entity.Node, x f64, y f64, width f64, height f64, theme string,
	catalog entity.AssetCatalog, mut plan entity.Plan) ! {
	logger := config.load().logger()
	group_style := catalog.group_styles[node.tag] or {
		logger.debug('IUVECAGO0001', node.tag)
		entity.GroupStyle{
			stroke:     if theme == 'dark' { '#667085' } else { '#98A2B3' }
			line_style: 'dashed'
		}
	}
	mut group_icon_data := group_style.icon_data
	if icon := catalog.service_icons[node.attr('icon-id')] {
		group_icon_data = icon.data_uri
	}
	plan.ops << entity.DrawOp{
		kind:      'group'
		id:        node.attr('id')
		label:     node.attr('title')
		x:         x
		y:         y
		width:     width
		height:    height
		fill:      safe_color(node.attr('fill'), 'none')
		stroke:    safe_color(node.attr('stroke'), group_style.stroke)
		style:     group_style.line_style
		icon_data: group_icon_data
		font_size: dimension(node.attr('font-size'), config.default_group_font_size, 'group font size')!
		radius:    8
	}
}
