module repository

import internal.config
import encoding.xml
import math
import strings
import internal.entity.model.common

pub interface SVGRenderer {
	render_svg(plan common.Plan) !string
}

struct SVG_RENDERER {
	config config.Configuration
}

pub fn init_svg_renderer(cfg config.Configuration) SVGRenderer {
	return SVG_RENDERER{
		config: cfg
	}
}

pub fn (rcvr SVG_RENDERER) render_svg(plan common.Plan) !string {
	logger := rcvr.config.logger()
	if plan.width <= 0 || plan.height <= 0 {
		logger.error('IRSRS0001', 'width=${plan.width} height=${plan.height}')
		return error('SVG dimensions must be positive')
	}
	mut out := strings.new_builder(2048)
	write_svg_header(mut out, plan)
	if plan.layers.len == 0 {
		write_connection_lines(mut out, plan.ops)
		write_visual_operations(mut out, plan.ops)
		write_connection_labels(mut out, plan.ops)
	} else {
		write_layered_operations(mut out, plan)
	}
	out.write_string('</svg>\n')
	logger.debug('IRSRS0002', 'operations=${plan.ops.len}')
	return out.str()
}

fn write_layered_operations(mut out strings.Builder, plan common.Plan) {
	for index, layer in ordered_draw_layers(plan.layers) {
		if !layer.visible {
			continue
		}
		layer_ops := ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
		out.write_string('<g id="vaws-layer-${index}" data-layer-id="${xml.escape_text(layer.id, xml.EscapeConfig{})}"')
		if layer.opacity < 1 {
			out.write_string(' opacity="${number(layer.opacity)}"')
		}
		out.write_string('>\n')
		write_connection_lines(mut out, layer_ops)
		write_visual_operations(mut out, layer_ops)
		write_connection_labels(mut out, layer_ops)
		out.write_string('</g>\n')
	}
	// Frame-owned metadata is unlayered and must remain above all frame layers.
	unlayered := plan.ops.filter(it.layer_id == '')
	write_connection_lines(mut out, unlayered)
	write_visual_operations(mut out, unlayered)
	write_connection_labels(mut out, unlayered)
}

fn ordered_draw_layers(layers []common.DrawLayer) []common.DrawLayer {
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
	mut ordered := []common.DrawLayer{}
	for index in order {
		ordered << layers[index]
	}
	return ordered
}

fn ordered_draw_operations(operations []common.DrawOp) []common.DrawOp {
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
	mut ordered := []common.DrawOp{}
	for index in order {
		ordered << operations[index]
	}
	return ordered
}

fn write_svg_header(mut out strings.Builder, plan common.Plan) {
	out.write_string('<?xml version="1.0" encoding="UTF-8"?>\n')
	out.write_string('<svg xmlns="http://www.w3.org/2000/svg" width="${number(plan.width)}" height="${number(plan.height)}" viewBox="0 0 ${number(plan.width)} ${number(plan.height)}">\n')
	out.write_string('<defs><marker id="vaws-arrow" markerWidth="10" markerHeight="10" refX="9" refY="5" orient="auto-start-reverse" markerUnits="strokeWidth"><path d="M 0 0 L 10 5 L 0 10 z" fill="context-stroke"/></marker></defs>\n')
	out.write_string('<rect x="0" y="0" width="100%" height="100%" fill="${plan.background}"/>\n')
}

fn number(value f64) string {
	rounded := math.round(value * 1000) / 1000
	if rounded == f64(int(rounded)) {
		return int(rounded).str()
	}
	return rounded.str()
}
