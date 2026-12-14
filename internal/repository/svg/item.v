module svg

import encoding.xml
import internal.config
import math
import strings
import internal.entity.model.common as diagram
import internal.repository.common as shared

fn write_port(mut out strings.Builder, op diagram.DrawOp) {
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
	if op.label != '' {
		out.write_string('<text x="${number(op.x + op.width / 2)}" y="${number(op.y + op.height / 2)}" dominant-baseline="middle" text-anchor="middle" fill="${op.text_color}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn write_item(mut out strings.Builder, op diagram.DrawOp, settings config.Settings) {
	requested_icon_size := if op.icon_size > 0 {
		op.icon_size
	} else {
		settings.default_icon_render_size
	}
	icon_size := math.min(requested_icon_size, math.min(op.width, op.height * 0.6))
	icon_x := op.x + (op.width - icon_size) / 2 + op.offset_x
	label_font_size := if op.font_size > 0 { op.font_size } else { settings.default_svg_font_size }
	label_lines := shared.wrap_item_label(op.label, int(math.max(1.0, math.floor(settings.default_item_label_width / (label_font_size * settings.default_item_label_char_width)))))
	line_height := label_font_size * settings.default_item_label_line_height
	label_height := f64(label_lines.len) * line_height
	icon_y := op.y + math.max(0.0, (op.height - icon_size - label_height) / 2) + op.offset_y
	if op.icon_data != '' {
		out.write_string('<image x="${number(icon_x)}" y="${number(icon_y)}" width="${number(icon_size)}" height="${number(icon_size)}" href="${xml.escape_text(op.icon_data, xml.EscapeConfig{})}"/>\n')
	} else {
		out.write_string('<circle cx="${number(icon_x + icon_size / 2)}" cy="${number(icon_y +
			icon_size / 2)}" r="${number(icon_size / 2)}" fill="#E0E7FF" stroke="#6366F1"/>\n')
	}
	if label_lines.len == 0 {
		return
	}
	write_item_label(mut out, op, icon_y + icon_size + label_font_size, label_lines, settings)
}

fn write_item_label(mut out strings.Builder, op diagram.DrawOp, label_y f64, lines []string,
	settings config.Settings) {
	label_font_size := if op.font_size > 0 { op.font_size } else { settings.default_svg_font_size }
	line_height := label_font_size * settings.default_item_label_line_height
	label_x := op.x + op.width / 2
	out.write_string('<text x="${number(label_x)}" y="${number(label_y)}" text-anchor="middle" fill="${op.text_color}" font-family="Assistant, sans-serif" font-size="${number(label_font_size)}">\n')
	for index, line in lines {
		dy := if index == 0 { 0.0 } else { line_height }
		out.write_string('<tspan x="${number(label_x)}" dy="${number(dy)}">${xml.escape_text(line, xml.EscapeConfig{})}</tspan>\n')
	}
	out.write_string('</text>\n')
}
