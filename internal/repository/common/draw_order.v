module common

import internal.entity.model.common as diagram_model

pub fn ordered_draw_layers(layers []diagram_model.DrawLayer) []diagram_model.DrawLayer {
	mut order := []int{}
	for index in 0 .. layers.len {
		order << index
	}
	for index in 1 .. order.len {
		key := order[index]
		mut cursor := index
		for cursor > 0 && layers[order[cursor - 1]].z_index > layers[key].z_index {
			order[cursor] = order[cursor - 1]
			cursor--
		}
		order[cursor] = key
	}
	mut ordered := []diagram_model.DrawLayer{}
	for index in order {
		ordered << layers[index]
	}
	return ordered
}

pub fn ordered_draw_operations(operations []diagram_model.DrawOp) []diagram_model.DrawOp {
	mut order := []int{}
	for index, operation in operations {
		if operation.visible {
			order << index
		}
	}
	for index in 1 .. order.len {
		key := order[index]
		mut cursor := index
		for cursor > 0 && operations[order[cursor - 1]].z_index > operations[key].z_index {
			order[cursor] = order[cursor - 1]
			cursor--
		}
		order[cursor] = key
	}
	mut ordered := []diagram_model.DrawOp{}
	for index in order {
		ordered << operations[index]
	}
	return ordered
}
