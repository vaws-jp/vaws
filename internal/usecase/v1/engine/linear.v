module engine

import internal.config
import internal.entity
import math

fn layout_children(children []entity.Node, ctx entity.LayoutContext, mut plan entity.Plan) ! {
	logger := config.load().logger()
	if ctx.depth > config.max_diagram_nesting_depth {
		return error('diagram nesting exceeds ${config.max_diagram_nesting_depth} levels')
	}
	visible := visible_layout_children(children)
	if visible.len == 0 {
		return
	}
	if ctx.layout in ['item-grid', 'item-grid-single'] {
		logger.debug('IUVELLC0001', 'items=${visible.len} single=${ctx.layout == 'item-grid-single'}')
		mut grid_context := ctx
		grid_context.single_column = ctx.layout == 'item-grid-single'
		layout_item_grid(visible, grid_context, mut plan)!
		return
	}
	logger.debug('IUVELLC0002', 'items=${visible.len} direction=${ctx.layout}')
	layout_linear_children(visible, ctx, mut plan)!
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

fn layout_linear_children(children []entity.Node, ctx entity.LayoutContext, mut plan entity.Plan) ! {
	is_horizontal := ctx.layout == 'horizontal' || ctx.layout == 'row'
	gap_size := if children.len == 1 { 0.0 } else { ctx.gap }
	weights, fixed_total, flexible_weight_total := measure_layout_children(children, is_horizontal,
		gap_size)!
	available := if is_horizontal { ctx.bounds.width } else { ctx.bounds.height }
	flexible_space := if flexible_weight_total > 0 {
		math.max(0.0, available - fixed_total)
	} else {
		0.0
	}
	mut cursor_x := ctx.bounds.x
	mut cursor_y := ctx.bounds.y
	for index, child in children {
		allocated_size := if flexible_weight_total > 0 {
			flexible_space * weights[index] / flexible_weight_total
		} else {
			0.0
		}
		child_width, child_height := layout_child_dimensions(child, allocated_size, ctx)!
		mut child_context := ctx
		child_context.bounds = entity.Bounds{
			x:      cursor_x
			y:      cursor_y
			width:  child_width
			height: child_height
		}
		child_context.depth++
		layout_node(child, child_context, mut plan)!
		if is_horizontal {
			cursor_x += child_width + gap_size
		} else {
			cursor_y += child_height + gap_size
		}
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

fn layout_child_dimensions(child entity.Node, size f64, ctx entity.LayoutContext) !(f64, f64) {
	is_horizontal := ctx.layout == 'horizontal' || ctx.layout == 'row'
	requested_main_size := if is_horizontal { child.attr('width') } else { child.attr('height') }
	main_size := if requested_main_size != '' {
		dimension(requested_main_size, 0, 'child size')!
	} else {
		size
	}
	child_width := if is_horizontal {
		main_size
	} else {
		requested := child.attr('width')
		if requested != '' {
			dimension(requested, 0, 'child width')!
		} else {
			ctx.bounds.width
		}
	}
	child_height := if is_horizontal {
		requested := child.attr('height')
		if requested != '' {
			dimension(requested, 0, 'child height')!
		} else {
			ctx.bounds.height
		}
	} else {
		main_size
	}
	return child_width, child_height
}
