module svg

import encoding.xml
import internal.config
import strings
import internal.entity.model.common as diagram

fn write_visual_operations(mut out strings.Builder, ops []diagram.DrawOp, settings config.Settings) {
	// Paint group backgrounds before connectors so opaque stacks cannot hide routes.
	for op in ops {
		if op.kind != 'group' || !op.visible {
			continue
		}
		if op.opacity != 1 {
			out.write_string('<g opacity="${number(op.opacity)}">\n')
		}
		write_group_frames(mut out, op)
		if op.opacity != 1 {
			out.write_string('</g>\n')
		}
	}
	write_connection_lines(mut out, ops, settings)
	for op in ops {
		if op.kind == 'line' || !op.visible {
			continue
		}
		if op.opacity == 1 {
			write_visual_operation(mut out, op, settings)
			continue
		}
		mut content := strings.new_builder(256)
		write_visual_operation(mut content, op, settings)
		out.write_string('<g opacity="${number(op.opacity)}">\n${content.str()}</g>\n')
	}
}

fn write_visual_operation(mut out strings.Builder, op diagram.DrawOp, settings config.Settings) {
	match op.kind {
		'metadata_tag' { write_metadata_tag(mut out, op) }
		'anchor_debug_box' { write_anchor_debug_box(mut out, op) }
		'anchor_debug_point' { write_anchor_debug_point(mut out, op) }
		'group' { write_group(mut out, op, settings) }
		'port' { write_port(mut out, op) }
		'item' { write_item(mut out, op, settings) }
		else { write_shape(mut out, op) }
	}
}

fn write_anchor_debug_box(mut out strings.Builder, op diagram.DrawOp) {
	out.write_string('<g data-vaws-debug="anchor">\n')
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" fill="none" stroke="${op.stroke}" stroke-width="${number(op.stroke_width)}" stroke-dasharray="5 3"/>\n')
	out.write_string('<text x="${number(op.x + 4)}" y="${number(op.y + 13)}" fill="${op.stroke}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	out.write_string('</g>\n')
}

fn write_anchor_debug_point(mut out strings.Builder, op diagram.DrawOp) {
	out.write_string('<g data-vaws-debug="anchor">\n')
	out.write_string('<circle cx="${number(op.x)}" cy="${number(op.y)}" r="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}" stroke-width="${number(op.stroke_width)}"><title>${xml.escape_text(op.label, xml.EscapeConfig{})}</title></circle>\n')
	out.write_string('</g>\n')
}

fn write_shape(mut out strings.Builder, op diagram.DrawOp) {
	match op.kind {
		'ellipse' {
			out.write_string('<ellipse cx="${number(op.x + op.width / 2)}" cy="${number(op.y +
				op.height / 2)}" rx="${number(op.width / 2)}" ry="${number(op.height / 2)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
		}
		else {
			out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
		}
	}
	if op.label != '' {
		anchor, text_x := shape_text_alignment(op)
		out.write_string('<text x="${number(text_x)}" y="${number(op.y + op.height / 2)}" dominant-baseline="middle"${anchor} fill="${op.text_color}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn shape_text_alignment(op diagram.DrawOp) (string, f64) {
	return match op.text_align {
		'center' { ' text-anchor="middle"', op.x + op.width / 2 }
		'end', 'right' { ' text-anchor="end"', op.x + op.width - 12 }
		else { '', op.x + 12 }
	}
}
