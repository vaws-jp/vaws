module repository

import internal.config
import internal.entity
import math
import strings

pub interface SVGRenderer {
	render_svg(plan entity.Plan) !string
}

struct SVG_RENDERER {
	config config.Configuration
}

pub fn init_svg_renderer(cfg config.Configuration) SVGRenderer {
	return SVG_RENDERER{
		config: cfg
	}
}

pub fn (rcvr SVG_RENDERER) render_svg(plan entity.Plan) !string {
	logger := rcvr.config.logger()
	if plan.width <= 0 || plan.height <= 0 {
		logger.error('IRSRS0001', 'width=${plan.width} height=${plan.height}')
		return error('SVG dimensions must be positive')
	}
	mut out := strings.new_builder(2048)
	write_svg_header(mut out, plan)
	write_connection_lines(mut out, plan.ops)
	write_visual_operations(mut out, plan.ops)
	write_connection_labels(mut out, plan.ops)
	out.write_string('</svg>\n')
	logger.debug('IRSRS0002', 'operations=${plan.ops.len}')
	return out.str()
}

fn write_svg_header(mut out strings.Builder, plan entity.Plan) {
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
