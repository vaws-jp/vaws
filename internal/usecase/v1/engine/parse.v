module engine

import encoding.xml
import internal.global
import internal.entity.model.ast

fn parse_document_with_logger(source string, logger global.LoggerInterface) !ast.ParsedDocument {
	logger.debug('IUVEPPDWL0001', 'bytes=${source.len}')
	parsed := xml.XMLDocument.from_string(source) or {
		logger.error('IUVEPPDWL0002', err.msg())
		return error('invalid XML: ${err}')
	}
	root := to_node(parsed.root)
	validate_document_root(root) or {
		logger.error('IUVEPPDWL0003', err.msg())
		return err
	}
	logger.debug('IUVEPPDWL0004', 'root=${root.tag}')
	return ast.ParsedDocument{
		syntax:   root
		semantic: analyze_document(root)!
	}
}

fn validate_document_root(root ast.Node) ! {
	if root.tag !in ['vaws', 'frame'] {
		return error('root must be <vaws> or <frame>; got <${root.tag}>')
	}
	if root.tag == 'vaws' {
		version := root.attr('version')
		if version != '' && version !in ['1', '1.0', '2', '2.0'] {
			return error('this V port supports XML language versions 1 and 2; got ${version}')
		}
	} else if root.attr('version') in ['2', '2.0'] {
		return error('XML language version 2 requires a <vaws> root')
	}
}

fn to_node(raw xml.XMLNode) ast.Node {
	mut node := ast.Node{
		tag: raw.name
	}
	node.attrs = decoded_attributes(raw.attributes)
	append_xml_children(raw.children, mut node)
	node.text = node.text.trim_space()
	return node
}

fn decoded_attributes(attributes map[string]string) map[string]string {
	mut decoded := map[string]string{}
	for key, value in attributes {
		decoded[key] = xml.unescape_text(value) or { value }
	}
	return decoded
}

fn append_xml_children(children []xml.XMLNodeContents, mut node ast.Node) {
	for child in children {
		match child {
			xml.XMLNode {
				child_index := node.children.len
				node.children << to_node(child)
				node.segments << ast.NodeSegment{
					kind:        .element
					child_index: child_index
				}
			}
			string {
				content := xml.unescape_text(child) or { child }
				node.text += content
				node.segments << ast.NodeSegment{
					kind:    .text
					content: content
				}
			}
			xml.XMLCData {
				node.text += child.text
				node.segments << ast.NodeSegment{
					kind:    .cdata
					content: child.text
				}
			}
			else {}
		}
	}
}
