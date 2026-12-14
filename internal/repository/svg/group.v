module svg

import encoding.xml
import internal.config
import math
import strings
import internal.entity.model.common as diagram

fn write_group_frames(mut out strings.Builder, op diagram.DrawOp) {
	dash := if op.style == 'dashed' { ' stroke-dasharray="6 4"' } else { '' }
	if op.stack_step > 0 {
		write_group_frame(mut out, op, op.x + op.stack_step * 2, op.y + op.stack_step * 2,
			op.fill, dash)
		write_group_frame(mut out, op, op.x + op.stack_step, op.y + op.stack_step, op.fill,
			dash)
	}
	write_group_frame(mut out, op, op.x, op.y, op.fill, dash)
}

fn write_group(mut out strings.Builder, op diagram.DrawOp, settings config.Settings) {
	tag_height := settings.default_item_size
	dash := if op.style == 'dashed' { ' stroke-dasharray="6 4"' } else { '' }
	if op.label != '' {
		icon_space := if op.icon_data != '' {
			settings.default_group_icon_label_space
		} else {
			settings.default_group_label_space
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
			settings.default_svg_font_size
		}
		out.write_string('<text x="${number(label_x)}" y="${number(op.y)}" dominant-baseline="middle" fill="${op.stroke}" font-family="Helvetica" font-size="${number(label_font_size)}">${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn write_group_frame(mut out strings.Builder, op diagram.DrawOp, x f64, y f64, fill string, dash string) {
	out.write_string('<rect x="${number(x)}" y="${number(y)}" width="${number(op.width)}" height="${number(op.height)}" rx="${number(op.radius)}" fill="${fill}" stroke="${op.stroke}"${dash}/>\n')
}
