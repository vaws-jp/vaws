module pptx

import internal.config
import math
import internal.entity.model.common as diagram_model
import internal.entity.model.pptx as pptx_model

fn append_connection_line(mut shapes []pptx_model.Shape, op diagram_model.DrawOp,
	settings config.Settings) {
	points := if op.points.len > 0 {
		op.points
	} else {
		[
			diagram_model.Point{ x: op.x, y: op.y },
			diagram_model.Point{ x: op.x2, y: op.y2 },
		]
	}
	if points.len < 2 {
		return
	}
	for index in 0 .. points.len - 1 {
		start := points[index]
		end := points[index + 1]
		shapes << pptx_model.Shape{
			name:         shape_name(op, 'connection-${index + 1}')
			kind:         'line'
			x:            math.min(start.x, end.x)
			y:            math.min(start.y, end.y)
			width:        math.abs(end.x - start.x)
			height:       math.abs(end.y - start.y)
			flip_h:       end.x < start.x
			flip_v:       end.y < start.y
			fill:         'none'
			stroke:       op.stroke
			stroke_width: if op.stroke_width > 0 {
				op.stroke_width
			} else {
				settings.default_line_stroke_width
			}
			dash:         match op.style {
				'dashed' { 'dash' }
				'dotted' { 'dot' }
				else { '' }
			}
			arrowhead:    op.arrowhead && index == points.len - 2
			opacity:      op.opacity
		}
	}
}

fn append_connection_labels(mut shapes []pptx_model.Shape, ops []diagram_model.DrawOp, layer_opacity f64,
	settings config.Settings) {
	for original in ops {
		if original.kind != 'line' || original.label == '' || !original.visible {
			continue
		}
		op := with_layer_opacity(original, layer_opacity)
		label_point := if op.points.len > 0 {
			op.points[op.points.len / 2]
		} else {
			diagram_model.Point{
				x: (op.x + op.x2) / 2
				y: (op.y + op.y2) / 2
			}
		}
		font_size := settings.default_connection_label_font_size
		shapes << pptx_model.Shape{
			name:        shape_name(op, 'connection-label')
			kind:        'text'
			x:           label_point.x + 4
			y:           label_point.y - font_size - 4
			width:       math.max(48.0, f64(op.label.len) * font_size * 0.7)
			height:      font_size + 4
			opacity:     op.opacity
			text:        [op.label]
			text_color:  op.stroke
			text_align:  'start'
			text_size:   font_size
			text_top:    true
			inset_left:  0
			inset_right: 0
		}
	}
}
