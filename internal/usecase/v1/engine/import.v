module engine

import internal.config
import encoding.csv
import internal.entity
import os

fn resolve_table_imports(mut node entity.Node, base_dir string) ! {
	logger := config.load().logger()
	for index in 0 .. node.children.len {
		if node.children[index].tag == 'table' && node.children[index].attr('src') != '' {
			source_path := node.children[index].attr('src')
			imported_children := import_table_rows(source_path, base_dir) or {
				logger.error('IUVEIRTI0001', '${source_path}: ${err.msg()}')
				return err
			}
			node.children[index].text = ''
			node.children[index].children = imported_children
			node.children[index].attrs.delete('src')
		} else if node.children[index].children.len > 0 {
			resolve_table_imports(mut node.children[index], base_dir)!
		}
	}
}

fn import_table_rows(source_path string, base_dir string) ![]entity.Node {
	logger := config.load().logger()
	logger.debug('IUVEIITR0001', source_path)
	if os.is_abs_path(source_path) || source_path.split(os.path_separator).contains('..') {
		return error('table import path must stay inside the input directory')
	}
	path := os.join_path(base_dir, source_path)
	content := os.read_file(path) or {
		return error('cannot read table import `${source_path}`: ${err}')
	}
	rows := parse_delimited_rows(content, table_delimiter(source_path)!)!
	if rows.len == 0 {
		return error('table import `${source_path}` is empty')
	}
	logger.debug('IUVEIITR0002', '${source_path}: ${rows.len} row(s)')
	return table_rows_to_nodes(rows)
}

fn table_delimiter(source_path string) !u8 {
	logger := config.load().logger()
	extension := os.file_ext(source_path).to_lower_ascii()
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

fn table_rows_to_nodes(rows [][]string) []entity.Node {
	mut nodes := []entity.Node{}
	for row_index, row in rows {
		mut row_node := entity.Node{
			tag: if row_index == 0 { 'header' } else { 'row' }
		}
		for value in row {
			row_node.children << entity.Node{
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
