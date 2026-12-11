module engine

import internal.config
import internal.entity
import math

fn layout_item_node(node entity.Node, x f64, y f64, width f64, height f64, theme string,
	catalog entity.AssetCatalog, mut plan entity.Plan, item_size f64) ! {
	service_id := node.attr('id')
	icon := catalog.service_icons[service_id] or {
		entity.ServiceIcon{
			name: 'Service ${service_id}'
		}
	}
	item_id := if node.attr('name') != '' { node.attr('name') } else { service_id }
	label := item_node_label(node, service_id, icon)
	plan.ops << entity.DrawOp{
		kind:           'item'
		id:             if service_id != '' { service_id } else { item_id }
		endpoint_alias: if item_id != service_id { item_id } else { '' }
		label:          label
		icon_data:      icon.data_uri
		x:              x
		y:              y
		width:          width
		height:         height
		offset_x:       signed_dimension(node.attr('dx'), 'item dx')!
		offset_y:       signed_dimension(node.attr('dy'), 'item dy')!
		icon_size:      item_size
		font_size:      dimension(node.attr('font-size'), config.default_item_font_size,
			'item font size')!
		text_color:     if theme == 'dark' { '#F2F4F7' } else { '#101828' }
	}
}

fn item_node_label(node entity.Node, service_id string, icon entity.ServiceIcon) string {
	if icon.data_uri != '' {
		return display_item_label(service_id, icon.name)
	}
	if node.attr('name') != '' {
		return node.attr('name')
	}
	return icon.name
}

fn uses_item_grid_layout(node entity.Node) bool {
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

fn layout_item_grid(children []entity.Node, x f64, y f64, width f64, height f64, theme string,
	catalog entity.AssetCatalog, item_size f64, single_column bool, mut plan entity.Plan,
	depth int) ! {
	logger := config.load().logger()
	if depth > config.max_diagram_nesting_depth {
		return error('diagram nesting exceeds ${config.max_diagram_nesting_depth} levels')
	}
	logger.debug('IUVEILIG0001', 'items=${children.len} single_column=${single_column} width=${width}')
	minimum_cell_width := math.max(config.default_item_grid_minimum_cell_width, item_size * config.default_item_grid_minimum_cell_scale)
	columns := if single_column {
		1
	} else {
		math.min(children.len, math.max(1, int(math.floor(width / minimum_cell_width))))
	}
	rows := (children.len + columns - 1) / columns
	row_height := if single_column {
		item_size + config.default_item_grid_single_row_extra_height
	} else {
		math.max(config.default_item_grid_minimum_row_height, item_size * config.default_item_grid_row_height_scale)
	}
	content_height := f64(rows) * row_height
	start_y := y + math.max(0.0, (height - content_height) / 2)
	column_spacing := width / f64(columns + 1)
	cell_width := math.min(minimum_cell_width, column_spacing)
	for index, child in children {
		column := index % columns
		row := index / columns
		cell_x := x + column_spacing * f64(column + 1) - cell_width / 2
		layout_node(child, cell_x, start_y + f64(row) * row_height, cell_width, row_height,
			theme, catalog, mut plan, item_size, depth + 1)!
	}
}
