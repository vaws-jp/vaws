module engine

import internal.config
import encoding.csv
import os
import internal.entity.model.ast

fn resolve_table_imports(mut node ast.Node, base_dir string) ! {
	mut table_data := map[string][]ast.Node{}
	for data_node in node.children {
		if data_node.tag != 'data' {
			continue
		}
		for source_node in data_node.children {
			if source_node.tag != 'table-data' {
				continue
			}
			id := source_node.attr('id')
			if id == '' {
				return error('<table-data> requires a non-empty id')
			}
			if id in table_data {
				return error('duplicate table data id `${id}`')
			}
			source_path := source_node.attr('src')
			if source_path == '' {
				return error('<table-data id="${id}"> requires a src attribute')
			}
			imported_rows := import_table_rows(source_path, base_dir, source_node.attr('format')) or {
				config.load().logger().error('IUVEIRTI0001', '${source_path}: ${err.msg()}')
				return err
			}
			table_data[id] = imported_rows
		}
	}
	resolve_table_nodes(mut node, base_dir, table_data)!
}

fn resolve_table_nodes(mut node ast.Node, base_dir string, table_data map[string][]ast.Node) ! {
	logger := config.load().logger()
	for index in 0 .. node.children.len {
		if node.children[index].tag == 'table' {
			source_path := node.children[index].attr('src')
			data_id := node.children[index].attr('data')
			if source_path != '' && data_id != '' {
				return error('<table> cannot combine src and data attributes')
			}
			if source_path != '' || data_id != '' {
				if node.children[index].text.trim_space() != '' || node.children[index].children.len > 0 {
					return error('<table> cannot combine imported data with inline rows')
				}
				mut imported_children := []ast.Node{}
				if source_path != '' {
					imported_children = import_table_rows(source_path, base_dir,
						node.children[index].attr('format')) or {
						logger.error('IUVEIRTI0001', '${source_path}: ${err.msg()}')
						return err
					}
				} else if rows := table_data[data_id] {
					imported_children = rows.clone()
				} else {
					return error('unknown table data id `${data_id}`')
				}
				node.children[index].text = ''
				node.children[index].children = imported_children
				node.children[index].attrs.delete('src')
				node.children[index].attrs.delete('data')
				node.children[index].attrs.delete('format')
			} else if node.children[index].children.len > 0 {
				resolve_table_nodes(mut node.children[index], base_dir, table_data)!
			}
		} else if node.children[index].children.len > 0 {
			resolve_table_nodes(mut node.children[index], base_dir, table_data)!
		}
	}
}

fn import_table_rows(source_path string, base_dir string, format string) ![]ast.Node {
	logger := config.load().logger()
	logger.debug('IUVEIITR0001', source_path)
	normalized_source_path := source_path.replace('\\', '/')
	if os.is_abs_path(source_path) || normalized_source_path.starts_with('/')
		|| normalized_source_path.split('/').contains('..') {
		return error('table import path must stay inside the input directory')
	}
	path := os.join_path(base_dir, source_path)
	content := os.read_file(path) or {
		return error('cannot read table import `${source_path}`: ${err}')
	}
	rows := parse_delimited_rows(content, table_delimiter(source_path, format)!)!
	if rows.len == 0 {
		return error('table import `${source_path}` is empty')
	}
	expected_columns := rows[0].len
	if expected_columns == 0 {
		return error('table import `${source_path}` must contain at least one column')
	}
	for row_index, row in rows {
		if row.len != expected_columns {
			return error('table import `${source_path}` row ${row_index + 1} has ${row.len} column(s), expected ${expected_columns}')
		}
	}
	logger.debug('IUVEIITR0002', '${source_path}: ${rows.len} row(s)')
	return table_rows_to_nodes(rows)
}

fn table_delimiter(source_path string, format string) !u8 {
	logger := config.load().logger()
	extension := if format != '' {
		'.${format.to_lower_ascii()}'
	} else {
		os.file_ext(source_path).to_lower_ascii()
	}
	if extension == '.tsv' {
		logger.debug('IUVEITD0001', 'detected TSV: ${source_path}')
		return u8(`\t`)
	}
	if extension == '.csv' {
		logger.debug('IUVEITD0002', 'detected CSV: ${source_path}')
		return u8(`,`)
	}
	logger.warn('IUVEITD0003', 'unsupported file extension: ${source_path}')
	return error('only CSV and TSV table imports are supported')
}

fn table_rows_to_nodes(rows [][]string) []ast.Node {
	mut nodes := []ast.Node{}
	for row_index, row in rows {
		mut row_node := ast.Node{
			tag: if row_index == 0 { 'header' } else { 'row' }
		}
		for value in row {
			row_node.children << ast.Node{
				tag:  'cell'
				text: value
			}
		}
		nodes << row_node
	}
	return nodes
}

fn parse_delimited_rows(content string, delimiter u8) ![][]string {
	mut reader := csv.new_reader(content, delimiter: delimiter)
	mut rows := [][]string{}
	for {
		row := reader.read() or {
			if err.msg().contains('end of file') {
				break
			}
			return error('invalid CSV: ${err}')
		}
		rows << row
	}
	return rows
}
