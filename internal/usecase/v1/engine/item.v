module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_item_node(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
	service_id := node.attr('id')
	icon := context.catalog.service_icons[service_id] or {
		common.ServiceIcon{
			name: 'Service ${service_id}'
		}
	}
	item_id := if node.attr('name') != '' { node.attr('name') } else { service_id }
	label := item_node_label(node, service_id, icon)
	plan.ops << common.DrawOp{
		kind:           'item'
		id:             if service_id != '' { service_id } else { item_id }
		endpoint_alias: if item_id != service_id { item_id } else { '' }
		label:          label
		icon_data:      icon.data_uri
		x:              context.bounds.x
		y:              context.bounds.y
		width:          context.bounds.width
		height:         context.bounds.height
		offset_x:       signed_dimension(node.attr('dx'), 'item dx', context.settings)!
		offset_y:       signed_dimension(node.attr('dy'), 'item dy', context.settings)!
		icon_size:      context.item_size
		font_size:      dimension(node.attr('font-size'), context.settings.default_item_font_size,
			'item font size', context.settings)!
		text_color:     if context.theme == 'dark' { '#F2F4F7' } else { '#101828' }
	}
}

fn item_node_label(node ast.Node, service_id string, icon common.ServiceIcon) string {
	if icon.data_uri != '' {
		return display_item_label(service_id, icon.name)
	}
	if node.attr('name') != '' {
		return node.attr('name')
	}
	return icon.name
}

fn uses_item_grid_layout(node ast.Node) bool {
	if node.children.len == 0 {
		return false
	}
	if node.tag !in ['generic-group', 'server-contents', 'auto-scaling-group', 'security-group']
		&& !node.attr('align').contains('spread') && !node.attr('align').contains('center') {
		return false
	}
	for child in node.children {
		if child.tag !in ['item', 'spacer', 'blank'] {
			return false
		}
	}
	return true
}

fn layout_item_grid(children []ast.Node, ctx request.LayoutContext, mut plan common.Plan) ! {
	context := ctx
	single_column := context.single_column
	logger := config.load().logger()
	if context.depth > context.settings.max_diagram_nesting_depth {
		return error('diagram nesting exceeds ${context.settings.max_diagram_nesting_depth} levels')
	}
	logger.debug('IUVEILIG0001', 'items=${children.len} single_column=${single_column} width=${context.bounds.width}')
	minimum_cell_width := math.max(context.settings.default_item_grid_minimum_cell_width,
		context.item_size * context.settings.default_item_grid_minimum_cell_scale)
	columns := if single_column {
		1
	} else {
		math.min(children.len, math.max(1, int(math.floor(context.bounds.width / minimum_cell_width))))
	}
	rows := (children.len + columns - 1) / columns
	desired_row_height := if single_column {
		context.item_size + context.settings.default_item_grid_single_row_extra_height
	} else {
		math.max(context.settings.default_item_grid_minimum_row_height,
			context.item_size * context.settings.default_item_grid_row_height_scale)
	}
	row_height := if rows > 0 && context.bounds.height > 0 {
		math.min(desired_row_height, context.bounds.height / f64(rows))
	} else {
		desired_row_height
	}
	content_height := f64(rows) * row_height
	start_y := context.bounds.y + math.max(0.0, (context.bounds.height - content_height) / 2)
	column_spacing := context.bounds.width / f64(columns + 1)
	cell_width := math.min(minimum_cell_width, column_spacing)
	for index, child in children {
		column := index % columns
		row := index / columns
		cell_x := context.bounds.x + column_spacing * f64(column + 1) - cell_width / 2
		mut child_context := context
		child_context.bounds = common.Bounds{
			x:      cell_x
			y:      start_y + f64(row) * row_height
			width:  cell_width
			height: row_height
		}
		child_context.depth++
		layout_node(child, child_context, mut plan)!
	}
}
