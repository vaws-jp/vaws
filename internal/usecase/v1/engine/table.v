module engine

import internal.config
import math
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_table(node ast.Node, context request.LayoutContext, mut plan common.Plan) ! {
	mut rows := [][]string{}
	mut header_rows := []bool{}
	mut alignments := []common.Alignment{}
	collect_inline_table_rows(node, mut rows, mut header_rows, mut alignments)!
	collect_xml_table_rows(node, mut rows, mut header_rows)
	if rows.len == 0 {
		return error('table must contain at least one row')
	}
	columns := table_column_count(rows)
	if columns == 0 {
		return error('table must contain at least one column')
	}
	row_height := dimension(node.attr('row-height'), context.settings.default_table_row_height,
		'table row height', context.settings)!
	if row_height * f64(rows.len) > context.bounds.height {
		return error('table content exceeds available height')
	}
	cell_width := context.bounds.width / f64(columns)
	for row_index, row in rows {
		mut row_ctx := context
		row_ctx.node = node
		row_ctx.bounds = common.Bounds{
			x:      context.bounds.x
			y:      context.bounds.y + f64(row_index) * row_height
			width:  cell_width
			height: row_height
		}
		row_ctx.depth = row_index
		append_table_row(row_ctx, row, header_rows[row_index], alignments, mut plan)!
	}
}

fn collect_inline_table_rows(node ast.Node, mut rows [][]string, mut header_rows []bool, mut alignments []common.Alignment) ! {
	if !node.text.contains('|') {
		return
	}
	table := parse_markdown_table(node.text)!
	for column in table.columns {
		alignments << column.align
	}
	for row in table.rows {
		mut cells := []string{}
		for cell in row.cells {
			cells << typed_cell_text(cell)
		}
		rows << cells
		header_rows << (row.kind == .header)
	}
}

fn collect_xml_table_rows(node ast.Node, mut rows [][]string, mut header_rows []bool) {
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

fn append_table_row(ctx request.LayoutContext, row []string, is_header bool, alignments []common.Alignment, mut plan common.Plan) ! {
	node := ctx.node
	fill := table_cell_fill(node, is_header, ctx.theme)
	text_color := table_cell_text_color(node, is_header, ctx.theme)
	font_size := table_cell_font_size(node, is_header, ctx.settings)!
	stroke := safe_color(node.attr('border-color'), if ctx.theme == 'dark' {
		'#667085'
	} else {
		'#94A3B8'
	})
	for column, cell in row {
		plan.ops << common.DrawOp{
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
			text_align: table_alignment(alignments, column)
			radius:     0
		}
	}
}

fn typed_cell_text(cell ast.Cell) string {
	mut content := ''
	for child in cell.children {
		match child {
			ast.Text { content += child.content }
			else {}
		}
	}
	return content
}

fn table_alignment(alignments []common.Alignment, column int) string {
	if column >= alignments.len {
		return 'start'
	}
	return match alignments[column] {
		.center { 'center' }
		.end { 'end' }
		else { 'start' }
	}
}

fn table_cell_fill(node ast.Node, is_header bool, theme string) string {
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

fn table_cell_text_color(node ast.Node, is_header bool, theme string) string {
	if is_header {
		return safe_color(node.attr('header-color'), '#FFFFFF')
	}
	return safe_color(node.attr('color'), if theme == 'dark' { '#F2F4F7' } else { '#101828' })
}

fn table_cell_font_size(node ast.Node, is_header bool, settings config.Settings) !f64 {
	if is_header {
		return dimension(node.attr('header-font-size'), settings.default_table_header_font_size,
			'table header font size', settings)
	}
	return dimension(node.attr('font-size'), settings.default_table_font_size, 'table font size',
		settings)
}
