module engine

import internal.entity

fn layout_node(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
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

fn is_container_node(node entity.Node) bool {
	is_visual_leaf := node.tag in ['rectangle', 'item', 'text', 'ellipse', 'circle', 'database']
	return node.tag in ['container', 'row', 'col', 'generic-group', 'group']
		|| (node.children.len > 0 && !is_visual_leaf)
}
