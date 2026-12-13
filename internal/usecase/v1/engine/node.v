module engine

import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_node(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
	first_op := plan.ops.len
	layout_node_content(node, context, mut plan)!
	apply_element_display(node, first_op, mut plan)!
}

fn layout_node_content(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
	if node.tag in ['spacer', 'blank'] {
		return
	}
	if node.tag == 'table' {
		layout_table(node, context, mut plan)!
		return
	}
	if is_container_node(node) {
		layout_container_node(node, context, mut plan)!
		return
	}
	if node.tag in ['data', 'metadata', 'connection', 'connections', 'line', 'port'] {
		return
	}
	if node.tag == 'item' {
		layout_item_node(node, context, mut plan)!
		return
	}
	layout_shape_node(node, context, mut plan)!
}

fn apply_element_display(node ast.Node, first_op int, mut plan common.Plan) ! {
	display := analyze_display(node)!
	for index in first_op .. plan.ops.len {
		plan.ops[index].visible = plan.ops[index].visible && display.visible
		plan.ops[index].opacity *= display.opacity
		plan.ops[index].z_index += display.z_index
	}
}

fn is_container_node(node ast.Node) bool {
	is_visual_leaf := node.tag in ['rectangle', 'item', 'text', 'ellipse', 'circle', 'database']
	return node.stacked || node.tag in ['container', 'row', 'col', 'generic-group', 'group']
		|| (node.children.len > 0 && !is_visual_leaf)
}
