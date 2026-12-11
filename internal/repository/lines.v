module repository

import encoding.xml
import internal.config
import internal.entity
import strings

fn write_connection_lines(mut out strings.Builder, ops []entity.DrawOp) {
	for op in ops {
		if op.kind != 'line' {
			continue
		}
		dash := match op.style {
			'dashed' { ' stroke-dasharray="6 4"' }
			'dotted' { ' stroke-dasharray="2 4"' }
			else { '' }
		}
		stroke_width := if op.stroke_width > 0 {
			op.stroke_width
		} else {
			config.default_line_stroke_width
		}
		marker := if op.arrowhead { ' marker-end="url(#vaws-arrow)"' } else { '' }
		if op.points.len > 0 {
			write_polyline(mut out, op, stroke_width, dash, marker)
		} else {
			out.write_string('<line x1="${number(op.x)}" y1="${number(op.y)}" x2="${number(op.x2)}" y2="${number(op.y2)}" stroke="${op.stroke}" stroke-width="${number(stroke_width)}"${dash}${marker}/>\n')
		}
	}
}

fn write_polyline(mut out strings.Builder, op entity.DrawOp, stroke_width f64, dash string,
	marker string) {
	out.write_string('<polyline points="')
	for index, point in op.points {
		if index > 0 {
			out.write_u8(` `)
		}
		out.write_string('${number(point.x)},${number(point.y)}')
	}
	out.write_string('" fill="none" stroke="${op.stroke}" stroke-width="${number(stroke_width)}"${dash}${marker}/>\n')
}

fn write_connection_labels(mut out strings.Builder, ops []entity.DrawOp) {
	for op in ops {
		if op.kind != 'line' || op.label == '' {
			continue
		}
		label_point := if op.points.len > 0 {
			op.points[op.points.len / 2]
		} else {
			entity.Point{
				x: (op.x + op.x2) / 2
				y: (op.y + op.y2) / 2
			}
		}
		out.write_string('<text x="${number(label_point.x + 4)}" y="${number(label_point.y - 4)}" fill="${op.stroke}" font-family="Assistant, sans-serif" font-size="${number(config.default_connection_label_font_size)}">${xml.escape_text(op.label,
			xml.EscapeConfig{})}</text>\n')
	}
}
