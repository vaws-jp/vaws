module engine

import x.markdown
import internal.entity.model.ast
import internal.entity.model.common

fn parse_markdown_table(content string) !ast.Table {
	source := dedent_markdown_table(content)
	mut processor := markdown.Markdown.new(markdown.Options{
		extensions: markdown.gfm()
	})
	document := processor.parse(source)
	table_node := find_markdown_table(document) or {
		return error('table content does not contain a Markdown table')
	}
	mut table := ast.Table{}
	mut header_alignments := []common.Alignment{}
	for section in table_node.children {
		if section.kind !in [.table_head, .table_body] {
			continue
		}
		for raw_row in section.children {
			if raw_row.kind != .table_row {
				continue
			}
			row_kind := if section.kind == .table_head {
				ast.RowKind.header
			} else {
				ast.RowKind.body
			}
			mut row := ast.Row{
				kind: row_kind
			}
			for raw_cell in raw_row.children {
				if raw_cell.kind != .table_cell {
					continue
				}
				content_text := raw_cell.literal
				mut cell := ast.Cell{}
				if content_text != '' {
					cell.children << ast.Element(ast.Text{
						content: content_text
					})
				}
				row.cells << cell
				if row_kind == .header {
					header_alignments << markdown_alignment(raw_cell.align)
				}
			}
			table.rows << row
		}
	}
	if table.rows.len == 0 || table.rows[0].cells.len == 0 {
		return error('table must contain at least one row and one column')
	}
	for alignment in header_alignments {
		table.columns << ast.Column{
			width: common.Dimension{
				unit: common.DimensionUnit.auto
			}
			align: alignment
		}
	}
	return table
}

fn find_markdown_table(node &markdown.Node) ?&markdown.Node {
	if node.kind == .table {
		return node
	}
	for child in node.children {
		if found := find_markdown_table(child) {
			return found
		}
	}
	return none
}

fn markdown_alignment(alignment markdown.Alignment) common.Alignment {
	return match alignment {
		.center { common.Alignment.center }
		.right { common.Alignment.end }
		else { common.Alignment.start }
	}
}

fn dedent_markdown_table(content string) string {
	lines := content.split('\n')
	mut common_indent := -1
	for line in lines {
		if line.trim_space() == '' {
			continue
		}
		indent := line.len - line.trim_left(' \t').len
		if common_indent < 0 || indent < common_indent {
			common_indent = indent
		}
	}
	if common_indent <= 0 {
		return content
	}
	mut normalized := []string{}
	for line in lines {
		normalized << remove_leading_indent(line, common_indent)
	}
	return normalized.join('\n')
}

fn remove_leading_indent(line string, maximum int) string {
	mut offset := 0
	for offset < line.len && offset < maximum && line[offset] in [` `, `\t`] {
		offset++
	}
	return line[offset..]
}
