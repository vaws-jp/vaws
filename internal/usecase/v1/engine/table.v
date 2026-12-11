module engine

import internal.config
import internal.entity
import math

fn layout_table(node entity.Node, context entity.LayoutContext, mut plan entity.Plan) ! {
	mut rows := [][]string{}
	mut header_rows := []bool{}
	collect_inline_table_rows(node, mut rows, mut header_rows)
	collect_xml_table_rows(node, mut rows, mut header_rows)
	if rows.len == 0 {
		return error('table must contain at least one row')
	}
	columns := table_column_count(rows)
	if columns == 0 {
		return error('table must contain at least one column')
	}
	row_height := dimension(node.attr('row-height'), config.default_table_row_height,
		'table row height')!
	if row_height * f64(rows.len) > context.bounds.height {
		return error('table content exceeds available height')
	}
	cell_width := context.bounds.width / f64(columns)
	for row_index, row in rows {
		mut row_ctx := context
		row_ctx.node = node
		row_ctx.bounds = entity.Bounds{
			x:      context.bounds.x
			y:      context.bounds.y + f64(row_index) * row_height
			width:  cell_width
			height: row_height
		}
		row_ctx.depth = row_index
		append_table_row(row_ctx, row, header_rows[row_index], mut plan)!
	}
}

fn collect_inline_table_rows(node entity.Node, mut rows [][]string, mut header_rows []bool) {
	if !node.text.contains('|') {
		return
	}
	for raw_line in node.text.split('\n') {
		line := raw_line.trim_space()
		if !line.contains('|') {
			continue
		}
		cells := pipe_table_cells(line)
		if cells.len == 0 || cells.all(it == '') || is_table_separator(line) {
			continue
		}
		rows << cells
		header_rows << (rows.len == 1)
	}
}

fn collect_xml_table_rows(node entity.Node, mut rows [][]string, mut header_rows []bool) {
	for child in node.children {
		if child.tag !in ['header', 'row'] {
			continue
		}
		mut cells := []string{}
		for cell in child.children {
			if cell.tag == 'cell' {
				cells << (if cell.text != '' { cell.text } else { cell.attr('value') })
			}
		}
		if cells.len > 0 {
			rows << cells
			header_rows << (child.tag == 'header')
		}
	}
}

fn table_column_count(rows [][]string) int {
	mut columns := 0
	for row in rows {
		columns = math.max(columns, row.len)
	}
	return columns
}

fn append_table_row(ctx entity.LayoutContext, row []string, is_header bool, mut plan entity.Plan) ! {
	node := ctx.node
	fill := table_cell_fill(node, is_header, ctx.theme)
	text_color := table_cell_text_color(node, is_header, ctx.theme)
	font_size := table_cell_font_size(node, is_header)!
	stroke := safe_color(node.attr('border-color'), if ctx.theme == 'dark' {
		'#667085'
	} else {
		'#94A3B8'
	})
	for column, cell in row {
		plan.ops << entity.DrawOp{
			kind:       'rect'
			id:         if ctx.depth == 0 && column == 0 { node.attr('id') } else { '' }
			label:      cell
			x:          ctx.bounds.x + f64(column) * ctx.bounds.width
			y:          ctx.bounds.y
			width:      ctx.bounds.width
			height:     ctx.bounds.height
			fill:       fill
			stroke:     stroke
			text_color: text_color
			font_size:  font_size
			radius:     0
		}
	}
}

fn table_cell_fill(node entity.Node, is_header bool, theme string) string {
	if is_header {
		return safe_color(node.attr('header-background-color'), if theme == 'dark' {
			'#344054'
		} else {
			'#2563EB'
		})
	}
	return safe_color(node.attr('background-color'), if theme == 'dark' {
		'#1D2939'
	} else {
		'#FFFFFF'
	})
}

fn table_cell_text_color(node entity.Node, is_header bool, theme string) string {
	if is_header {
		return safe_color(node.attr('header-color'), '#FFFFFF')
	}
	return safe_color(node.attr('color'), if theme == 'dark' { '#F2F4F7' } else { '#101828' })
}

fn table_cell_font_size(node entity.Node, is_header bool) !f64 {
	if is_header {
		return dimension(node.attr('header-font-size'), config.default_table_header_font_size,
			'table header font size')
	}
	return dimension(node.attr('font-size'), config.default_table_font_size, 'table font size')
}

fn pipe_table_cells(line string) []string {
	mut normalized := line.trim_space()
	if normalized.starts_with('|') {
		normalized = normalized[1..]
	}
	if normalized.ends_with('|') {
		normalized = normalized[..normalized.len - 1]
	}
	return normalized.split('|').map(it.trim_space().replace(r'\|', '|'))
}

fn is_table_separator(line string) bool {
	mut content := line.replace('|', '').trim_space()
	if content == '' {
		return false
	}
	content = content.replace(':', '').replace('-', '').replace(' ', '')
	return content == ''
}
