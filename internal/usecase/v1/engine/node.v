module engine

import internal.entity

fn layout_node(node entity.Node, x f64, y f64, width f64, height f64, theme string,
	catalog entity.AssetCatalog, mut plan entity.Plan, item_size f64, depth int) ! {
	if node.tag in ['spacer', 'blank'] {
		return
	}
	if node.tag == 'table' {
		layout_table(node, x, y, width, height, theme, mut plan)!
		return
	}
	if is_container_node(node) {
		layout_container_node(node, x, y, width, height, theme, catalog, mut plan, item_size,
			depth)!
		return
	}
	if node.tag in ['data', 'metadata', 'connection', 'connections', 'line', 'port'] {
		return
	}
	if node.tag == 'item' {
		layout_item_node(node, x, y, width, height, theme, catalog, mut plan, item_size)!
		return
	}
	layout_shape_node(node, x, y, width, height, theme, mut plan)!
}

fn is_container_node(node entity.Node) bool {
	is_visual_leaf := node.tag in ['rectangle', 'item', 'text', 'ellipse', 'circle', 'database']
	return node.tag in ['container', 'row', 'col', 'generic-group', 'group']
		|| (node.children.len > 0 && !is_visual_leaf)
}
