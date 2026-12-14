module svg

import encoding.xml
import internal.config
import strings
import internal.entity.model.common as diagram

fn write_connection_lines(mut out strings.Builder, ops []diagram.DrawOp, settings config.Settings) {
	for op in ops {
		if op.kind != 'line' || !op.visible {
			continue
		}
		style_attrs := line_style_attrs(op, settings)
		if op.points.len > 0 {
			write_polyline(mut out, op.points, style_attrs, op.opacity)
		} else {
			out.write_string('<line x1="${number(op.x)}" y1="${number(op.y)}" x2="${number(op.x2)}" y2="${number(op.y2)}" ${style_attrs}${line_opacity(op.opacity)}/>\n')
		}
	}
}

fn line_style_attrs(op diagram.DrawOp, settings config.Settings) string {
	dash := match op.style {
		'dashed' { ' stroke-dasharray="6 4"' }
		'dotted' { ' stroke-dasharray="2 4"' }
		else { '' }
	}
	stroke_width := if op.stroke_width > 0 {
		op.stroke_width
	} else {
		settings.default_line_stroke_width
	}
	marker := if op.arrowhead { ' marker-end="url(#vaws-arrow)"' } else { '' }
	return 'stroke="${op.stroke}" stroke-width="${number(stroke_width)}"${dash}${marker}'
}

fn write_polyline(mut out strings.Builder, points []diagram.Point, style_attrs string, opacity f64) {
	out.write_string('<polyline points="')
	for index, point in points {
		if index > 0 {
			out.write_u8(` `)
		}
		out.write_string('${number(point.x)},${number(point.y)}')
	}
	out.write_string('" fill="none" ${style_attrs}${line_opacity(opacity)}/>\n')
}

fn write_connection_labels(mut out strings.Builder, ops []diagram.DrawOp, settings config.Settings) {
	for op in ops {
		if op.kind != 'line' || op.label == '' || !op.visible {
			continue
		}
		label_point := if op.points.len > 0 {
			op.points[op.points.len / 2]
		} else {
			diagram.Point{
				x: (op.x + op.x2) / 2
				y: (op.y + op.y2) / 2
			}
		}
		out.write_string('<text x="${number(label_point.x + 4)}" y="${number(label_point.y - 4)}" fill="${op.stroke}" font-family="Assistant, sans-serif" font-size="${number(settings.default_connection_label_font_size)}"${line_opacity(op.opacity)}>${xml.escape_text(op.label, xml.EscapeConfig{})}</text>\n')
	}
}

fn line_opacity(opacity f64) string {
	return if opacity == 1 { '' } else { ' opacity="${number(opacity)}"' }
}
