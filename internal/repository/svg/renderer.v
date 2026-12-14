module svg

import internal.config
import encoding.xml
import math
import strings
import internal.entity.model.svg as svg_model
import internal.entity.model.common as diagram
import internal.repository.common as shared

pub interface SVGRenderer {
	render_svg(plan diagram.Plan) !svg_model.Document
}

struct SVG_RENDERER {
	config config.Configuration
}

pub fn init_svg_renderer(cfg config.Configuration) SVGRenderer {
	return SVG_RENDERER{
		config: cfg
	}
}

pub fn (rcvr SVG_RENDERER) render_svg(plan diagram.Plan) !svg_model.Document {
	logger := rcvr.config.logger()
	settings := rcvr.config.settings()
	if plan.width <= 0 || plan.height <= 0 {
		logger.error('IRSRRS0001', 'width=${plan.width} height=${plan.height}')
		return error('SVG dimensions must be positive')
	}
	mut out := strings.new_builder(2048)
	write_svg_header(mut out, plan, settings)
	if plan.layers.len == 0 {
		write_visual_operations(mut out, plan.ops, settings)
		write_connection_labels(mut out, plan.ops, settings)
	} else {
		write_layered_operations(mut out, plan, settings)
	}
	out.write_string('</svg>\n')
	logger.debug('IRSRRS0002', 'operations=${plan.ops.len}')
	return svg_model.Document{
		xml: out.str()
	}
}

fn write_layered_operations(mut out strings.Builder, plan diagram.Plan, settings config.Settings) {
	for index, layer in shared.ordered_draw_layers(plan.layers) {
		if !layer.visible {
			continue
		}
		layer_ops := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == layer.id))
		out.write_string('<g id="vaws-layer-${index}" data-layer-id="${xml.escape_text(layer.id, xml.EscapeConfig{})}"')
		if layer.opacity < 1 {
			out.write_string(' opacity="${number(layer.opacity)}"')
		}
		out.write_string('>\n')
		write_visual_operations(mut out, layer_ops, settings)
		write_connection_labels(mut out, layer_ops, settings)
		out.write_string('</g>\n')
	}
	// Frame-owned metadata is unlayered and must remain above all frame layers.
	unlayered := shared.ordered_draw_operations(plan.ops.filter(it.layer_id == ''))
	write_visual_operations(mut out, unlayered, settings)
	write_connection_labels(mut out, unlayered, settings)
}

fn write_svg_header(mut out strings.Builder, plan diagram.Plan, settings config.Settings) {
	marker_size := svg_arrowhead_marker_size(settings.default_arrowhead_size)
	out.write_string('<?xml version="1.0" encoding="UTF-8"?>\n')
	out.write_string('<svg xmlns="http://www.w3.org/2000/svg" width="${number(plan.width)}" height="${number(plan.height)}" viewBox="0 0 ${number(plan.width)} ${number(plan.height)}">\n')
	out.write_string('<defs><marker id="vaws-arrow" markerWidth="${number(marker_size)}" markerHeight="${number(marker_size)}" refX="${number(marker_size - 1)}" refY="${number(marker_size / 2)}" orient="auto-start-reverse" markerUnits="strokeWidth"><path d="M 0 0 L ${number(marker_size)} ${number(marker_size / 2)} L 0 ${number(marker_size)} z" fill="context-stroke"/></marker></defs>\n')
	out.write_string('<rect x="0" y="0" width="100%" height="100%" fill="${plan.background}"/>\n')
}

fn svg_arrowhead_marker_size(size string) f64 {
	return match size {
		'm' { 10 }
		'l' { 14 }
		else { 6 }
	}
}

fn number(value f64) string {
	rounded := math.round(value * 1000) / 1000
	if rounded == f64(int(rounded)) {
		return int(rounded).str()
	}
	return rounded.str()
}
