module engine

import internal.config
import internal.entity
import math

fn layout_children(children []entity.Node, x f64, y f64, width f64, height f64, layout string,
	gap f64, theme string, catalog entity.AssetCatalog, item_size f64, mut plan entity.Plan,
	depth int) ! {
	logger := config.load().logger()
	if depth > config.max_diagram_nesting_depth {
		return error('diagram nesting exceeds ${config.max_diagram_nesting_depth} levels')
	}
	visible := visible_layout_children(children)
	if visible.len == 0 {
		return
	}
	if layout in ['item-grid', 'item-grid-single'] {
		logger.debug('IUVELLC0001', 'items=${visible.len} single=${layout == 'item-grid-single'}')
		layout_item_grid(visible, x, y, width, height, theme, catalog, item_size, layout == 'item-grid-single', mut
			plan, depth)!
		return
	}
	logger.debug('IUVELLC0002', 'items=${visible.len} direction=${layout}')
	layout_linear_children(visible, x, y, width, height, layout, gap, theme, catalog,
		item_size, mut plan, depth)!
}

fn visible_layout_children(children []entity.Node) []entity.Node {
	mut visible := []entity.Node{}
	for child in children {
		if child.tag in ['data', 'metadata', 'connections', 'connection', 'line', 'port', 'frame',
			'frames', 'vaws', 'xaligo'] {
			continue
		}
		visible << child
	}
	return visible
}

fn layout_linear_children(children []entity.Node, x f64, y f64, width f64, height f64,
	layout string, gap f64, theme string, catalog entity.AssetCatalog, item_size f64,
	mut plan entity.Plan, depth int) ! {
	is_horizontal := layout == 'horizontal' || layout == 'row'
	gap_size := if children.len == 1 { 0.0 } else { gap }
	weights, fixed_total, flexible_weight_total := measure_layout_children(children, is_horizontal,
		gap_size)!
	available := if is_horizontal { width } else { height }
	flexible_space := if flexible_weight_total > 0 {
		math.max(0.0, available - fixed_total)
	} else {
		0.0
	}
	mut cursor_x := x
	mut cursor_y := y
	for index, child in children {
		next_cursor := layout_linear_child(child, weights[index], flexible_weight_total,
			flexible_space, is_horizontal, width, height, gap_size, theme, catalog, item_size, mut
			plan, depth, cursor_x, cursor_y)!
		cursor_x = next_cursor.x
		cursor_y = next_cursor.y
	}
}

fn measure_layout_children(children []entity.Node, is_horizontal bool, gap_size f64) !([]f64, f64, f64) {
	mut fixed_total := gap_size * f64(children.len - 1)
	mut flexible_weight_total := 0.0
	mut weights := []f64{}
	for child in children {
		measure := if is_horizontal { child.attr('width') } else { child.attr('height') }
		if measure == '' {
			weight_text := if child.attr('weight') != '' {
				child.attr('weight')
			} else if is_horizontal {
				child.attr('span')
			} else if child.attr('row') != '' {
				child.attr('row')
			} else {
				child.attr('span')
			}
			weight := dimension(weight_text, config.default_child_weight, 'child weight')!
			if weight <= 0 {
				return error('child weight must be greater than zero')
			}
			weights << weight
			flexible_weight_total += weight
		} else {
			fixed_total += dimension(measure, 0, 'child size')!
			weights << 0
		}
	}
	return weights, fixed_total, flexible_weight_total
}

fn layout_linear_child(child entity.Node, weight f64, flexible_weight_total f64, flexible_space f64,
	is_horizontal bool, width f64, height f64, gap f64, theme string,
	catalog entity.AssetCatalog, item_size f64, mut plan entity.Plan, depth int,
	cursor_x f64, cursor_y f64) !entity.Point {
	child_width, child_height := layout_child_dimensions(child, weight, flexible_weight_total,
		flexible_space, is_horizontal, width, height)!
	layout_node(child, cursor_x, cursor_y, child_width, child_height, theme, catalog, mut
		plan, item_size, depth + 1)!
	if is_horizontal {
		return entity.Point{
			x: cursor_x + child_width + gap
			y: cursor_y
		}
	}
	return entity.Point{
		x: cursor_x
		y: cursor_y + child_height + gap
	}
}

fn layout_child_dimensions(child entity.Node, weight f64, flexible_weight_total f64,
	flexible_space f64, is_horizontal bool, width f64, height f64) !(f64, f64) {
	requested_main_size := if is_horizontal { child.attr('width') } else { child.attr('height') }
	main_size := if requested_main_size != '' {
		dimension(requested_main_size, 0, 'child size')!
	} else if flexible_weight_total > 0 {
		flexible_space * weight / flexible_weight_total
	} else {
		0.0
	}
	child_width := if is_horizontal {
		main_size
	} else {
		requested := child.attr('width')
		if requested != '' {
			dimension(requested, 0, 'child width')!
		} else {
			width
		}
	}
	child_height := if is_horizontal {
		requested := child.attr('height')
		if requested != '' {
			dimension(requested, 0, 'child height')!
		} else {
			height
		}
	} else {
		main_size
	}
	return child_width, child_height
}
