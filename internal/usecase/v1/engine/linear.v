module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_children(children []ast.Node, ctx request.LayoutContext, mut plan common.Plan) ! {
	logger := config.load().logger()
	if ctx.depth > ctx.settings.max_diagram_nesting_depth {
		return error('diagram nesting exceeds ${ctx.settings.max_diagram_nesting_depth} levels')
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

fn visible_layout_children(children []ast.Node) []ast.Node {
	mut visible := []ast.Node{}
	for child in children {
		if child.tag in ['data', 'metadata', 'connections', 'connection', 'line', 'anchor', 'port',
			'frame', 'frames', 'vaws'] {
			continue
		}
		visible << child
	}
	return visible
}

fn layout_linear_children(children []ast.Node, ctx request.LayoutContext, mut plan common.Plan) ! {
	is_horizontal := ctx.layout == 'horizontal' || ctx.layout == 'row'
	gap_size := if children.len == 1 { 0.0 } else { ctx.gap }
	weights, fixed_total, flexible_weight_total := measure_layout_children(children, ctx)!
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
		child_context.bounds = common.Bounds{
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
			next_header_overhang := if index + 1 < children.len {
				layout_top_overhang(children[index + 1], ctx.catalog, ctx.settings)!
			} else {
				0.0
			}
			cursor_y += child_height + gap_size + next_header_overhang
		}
	}
}

fn measure_layout_children(children []ast.Node, ctx request.LayoutContext) !([]f64, f64, f64) {
	is_horizontal := ctx.layout == 'horizontal' || ctx.layout == 'row'
	gap_size := if children.len == 1 { 0.0 } else { ctx.gap }
	mut fixed_total := gap_size * f64(children.len - 1)
	mut flexible_weight_total := 0.0
	mut weights := []f64{}
	for index, child in children {
		if !is_horizontal && index > 0 {
			fixed_total += layout_top_overhang(child, ctx.catalog, ctx.settings)!
		}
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
			weight := dimension(weight_text, ctx.settings.default_child_weight, 'child weight',
				ctx.settings)!
			if weight <= 0 {
				return error('child weight must be greater than zero')
			}
			weights << weight
			flexible_weight_total += weight
		} else {
			fixed_total += dimension(measure, 0, 'child size', ctx.settings)!
			weights << 0
		}
	}
	return weights, fixed_total, flexible_weight_total
}

fn group_header_overhang(node ast.Node, catalog common.AssetCatalog, settings config.Settings) f64 {
	if !is_container_node(node) || node.tag in ['container', 'row', 'col'] {
		return 0
	}
	has_catalog_icon := if style := catalog.group_styles[node.tag] {
		style.icon_data != ''
	} else {
		false
	}
	has_service_icon := if icon := catalog.service_icons[node.attr('icon-id')] {
		icon.data_uri != ''
	} else {
		false
	}
	if node.attr('title') != '' || has_catalog_icon || has_service_icon {
		return settings.default_item_size / 2
	}
	return 0
}

fn layout_top_overhang(node ast.Node, catalog common.AssetCatalog, settings config.Settings) !f64 {
	own_overhang := group_header_overhang(node, catalog, settings)
	if own_overhang > 0 || !is_container_node(node) {
		return own_overhang
	}
	children := visible_layout_children(node.children)
	if children.len == 0 {
		return 0
	}
	mut children_overhang := 0.0
	if container_layout(node) in ['horizontal', 'row'] {
		for child in children {
			children_overhang = math.max(children_overhang, layout_top_overhang(child, catalog,
				settings)!)
		}
	} else {
		children_overhang = layout_top_overhang(children[0], catalog, settings)!
	}
	return math.max(0.0, children_overhang - container_padding(node, settings)!)
}

fn layout_child_dimensions(child ast.Node, size f64, ctx request.LayoutContext) !(f64, f64) {
	is_horizontal := ctx.layout == 'horizontal' || ctx.layout == 'row'
	requested_main_size := if is_horizontal { child.attr('width') } else { child.attr('height') }
	main_size := if requested_main_size != '' {
		dimension(requested_main_size, 0, 'child size', ctx.settings)!
	} else {
		size
	}
	child_width := if is_horizontal {
		main_size
	} else {
		requested := child.attr('width')
		if requested != '' {
			dimension(requested, 0, 'child width', ctx.settings)!
		} else {
			ctx.bounds.width
		}
	}
	child_height := if is_horizontal {
		requested := child.attr('height')
		if requested != '' {
			dimension(requested, 0, 'child height', ctx.settings)!
		} else {
			ctx.bounds.height
		}
	} else {
		main_size
	}
	return child_width, child_height
}
