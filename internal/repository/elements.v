module repository

import encoding.xml
import internal.config
import math
import strings
import internal.entity.model.common

fn write_visual_operations(mut out strings.Builder, ops []common.DrawOp) {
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
	write_connection_lines(mut out, ops)
	for op in ops {
		if op.kind == 'line' || !op.visible {
			continue
		}
		if op.opacity == 1 {
			write_visual_operation(mut out, op)
			continue
		}
		mut content := strings.new_builder(256)
		write_visual_operation(mut content, op)
		out.write_string('<g opacity="${number(op.opacity)}">\n${content.str()}</g>\n')
	}
}

fn write_visual_operation(mut out strings.Builder, op common.DrawOp) {
	match op.kind {
		'metadata_tag' { write_metadata_tag(mut out, op) }
		'anchor_debug_box' { write_anchor_debug_box(mut out, op) }
		'anchor_debug_point' { write_anchor_debug_point(mut out, op) }
		'group' { write_group(mut out, op) }
		'port' { write_port(mut out, op) }
		'item' { write_item(mut out, op) }
		else { write_shape(mut out, op) }
	}
}

fn write_anchor_debug_box(mut out strings.Builder, op common.DrawOp) {
	out.write_string('<g data-vaws-debug="anchor">\n')
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" fill="none" stroke="${op.stroke}" stroke-width="${number(op.stroke_width)}" stroke-dasharray="5 3"/>\n')
	out.write_string('<text x="${number(op.x + 4)}" y="${number(op.y + 13)}" fill="${op.stroke}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	out.write_string('</g>\n')
}

fn write_anchor_debug_point(mut out strings.Builder, op common.DrawOp) {
	out.write_string('<g data-vaws-debug="anchor">\n')
	out.write_string('<circle cx="${number(op.x)}" cy="${number(op.y)}" r="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}" stroke-width="${number(op.stroke_width)}"><title>${xml.escape_text(op.label, xml.EscapeConfig{})}</title></circle>\n')
	out.write_string('</g>\n')
}

fn write_metadata_tag(mut out strings.Builder, op common.DrawOp) {
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
	out.write_string('<text x="${number(op.x + 8)}" y="${number(op.y + op.height / 2)}" dominant-baseline="middle" fill="${op.text_color}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
}

fn write_group_frames(mut out strings.Builder, op common.DrawOp) {
	dash := if op.style == 'dashed' { ' stroke-dasharray="6 4"' } else { '' }
	if op.stack_step > 0 {
		write_group_frame(mut out, op, op.x + op.stack_step * 2, op.y + op.stack_step * 2,
			op.fill, dash)
		write_group_frame(mut out, op, op.x + op.stack_step, op.y + op.stack_step, op.fill,
			dash)
	}
	write_group_frame(mut out, op, op.x, op.y, op.fill, dash)
}

fn write_group(mut out strings.Builder, op common.DrawOp) {
	tag_height := config.default_item_size
	dash := if op.style == 'dashed' { ' stroke-dasharray="6 4"' } else { '' }
	if op.label != '' {
		icon_space := if op.icon_data != '' {
			config.default_group_icon_label_space
		} else {
			config.default_group_label_space
		}
		tag_width := math.min(op.width - 16, math.max(80.0, f64(op.label.len) * 7 + icon_space + 12))
		tag_tip := math.min(op.width - 2, tag_width + 14)
		tag_top := op.y - tag_height / 2
		tag_bottom := op.y + tag_height / 2
		out.write_string('<path d="M ${number(op.x - 2)} ${number(tag_top)} H ${number(op.x +
			tag_width)} L ${number(op.x + tag_tip)} ${number(op.y)} L ${number(op.x + tag_width)} ${number(tag_bottom)} H ${number(op.x - 2)} Z" fill="#FFFFFF" stroke="${op.stroke}"${dash}/>\n')
	}
	if op.icon_data != '' {
		tag_top := op.y - tag_height / 2
		out.write_string('<image x="${number(op.x - 2)}" y="${number(tag_top)}" width="${number(tag_height)}" height="${number(tag_height)}" href="${xml.escape_text(op.icon_data, xml.EscapeConfig{})}"/>\n')
	}
	if op.label != '' {
		label_x := if op.icon_data != '' { op.x + 34 } else { op.x + 10 }
		label_font_size := if op.font_size > 0 {
			op.font_size
		} else {
			config.default_svg_font_size
		}
		label_y := op.y
		out.write_string('<text x="${number(label_x)}" y="${number(label_y)}" dominant-baseline="middle" fill="${op.stroke}" font-family="Helvetica" font-size="${number(label_font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn write_group_frame(mut out strings.Builder, op common.DrawOp, x f64, y f64, fill string, dash string) {
	out.write_string('<rect x="${number(x)}" y="${number(y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${fill}" stroke="${op.stroke}"${dash}/>\n')
}

fn write_port(mut out strings.Builder, op common.DrawOp) {
	out.write_string('<rect x="${number(op.x)}" y="${number(op.y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${op.fill}" stroke="${op.stroke}"/>\n')
	if op.label != '' {
		out.write_string('<text x="${number(op.x + op.width / 2)}" y="${number(op.y + op.height / 2)}" dominant-baseline="middle" text-anchor="middle" fill="${op.text_color}" font-family="Helvetica" font-size="${number(op.font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn write_item(mut out strings.Builder, op common.DrawOp) {
	requested_icon_size := if op.icon_size > 0 {
		op.icon_size
	} else {
		config.default_icon_render_size
	}
	icon_size := math.min(requested_icon_size, math.min(op.width, op.height * 0.6))
	icon_x := op.x + (op.width - icon_size) / 2 + op.offset_x
	label_font_size := if op.font_size > 0 { op.font_size } else { config.default_svg_font_size }
	label_lines := wrap_item_label(op.label, int(math.max(1.0, math.floor(config.default_item_label_width / (label_font_size * config.default_item_label_char_width)))))
	line_height := label_font_size * config.default_item_label_line_height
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
	write_item_label(mut out, op, icon_y + icon_size + label_font_size, label_lines)
}

fn write_item_label(mut out strings.Builder, op common.DrawOp, label_y f64, lines []string) {
	label_font_size := if op.font_size > 0 { op.font_size } else { config.default_svg_font_size }
	line_height := label_font_size * config.default_item_label_line_height
	label_x := op.x + op.width / 2
	out.write_string('<text x="${number(label_x)}" y="${number(label_y)}" text-anchor="middle" fill="${op.text_color}" font-family="Assistant, sans-serif" font-size="${number(label_font_size)}">\n')
	for index, line in lines {
		dy := if index == 0 { 0.0 } else { line_height }
		out.write_string('<tspan x="${number(label_x)}" dy="${number(dy)}">${xml.escape_text(line, xml.EscapeConfig{})}</tspan>\n')
	}
	out.write_string('</text>\n')
}

fn write_shape(mut out strings.Builder, op common.DrawOp) {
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

fn shape_text_alignment(op common.DrawOp) (string, f64) {
	return match op.text_align {
		'center' { ' text-anchor="middle"', op.x + op.width / 2 }
		'end', 'right' { ' text-anchor="end"', op.x + op.width - 12 }
		else { '', op.x + 12 }
	}
}

fn wrap_item_label(label string, max_chars int) []string {
	if label == '' {
		return []
	}
	mut lines := []string{}
	mut current := ''
	for word in label.split(' ') {
		if current != '' && current.len + word.len + 1 > max_chars {
			lines << current
			current = ''
		}
		if word.len > max_chars {
			if current != '' {
				lines << current
				current = ''
			}
			append_word_chunks(word, max_chars, mut lines)
		} else if current == '' {
			current = word
		} else {
			current += ' ${word}'
		}
	}
	if current != '' {
		lines << current
	}
	return lines
}

fn append_word_chunks(word string, max_chars int, mut lines []string) {
	mut offset := 0
	for offset < word.len {
		end := math.min(offset + max_chars, word.len)
		lines << word[offset..end]
		offset = end
	}
}
