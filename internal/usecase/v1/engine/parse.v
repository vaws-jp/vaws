module engine

import encoding.xml
import internal.global
import internal.config
import internal.entity.model.ast

fn parse_document_with_logger(source string, logger global.LoggerInterface,
	settings config.Settings) !ast.ParsedDocument {
	logger.debug('IUVEPPDWL0001', 'bytes=${source.len}')
	parsed := xml.XMLDocument.from_string(source) or {
		logger.error('IUVEPPDWL0002', err.msg())
		return error('invalid XML: ${err}')
	}
	mut root := to_node(parsed.root)
	normalize_stacks(mut root)!
	normalize_connection_endpoints(mut root)!
	validate_document_root(root) or {
		logger.error('IUVEPPDWL0003', err.msg())
		return err
	}
	logger.debug('IUVEPPDWL0004', 'root=${root.tag}')
	return ast.ParsedDocument{
		syntax:   root
		semantic: analyze_document(root, settings)!
	}
}

// A stack decorates one group without adding a layout or connection endpoint.
fn normalize_stacks(mut node ast.Node) ! {
	for mut child in node.children {
		if child.tag == 'stack' {
			if child.children.len != 1 || child.text != '' || !config.is_group_tag(child.children[0].tag) {
				return error('<stack> requires exactly one group')
			}
			if child.attrs.len != 0 {
				return error('set attributes on the group inside <stack>')
			}
			group := child.children[0]
			child = group
			child.stacked = true
		}
		normalize_stacks(mut child)!
	}
}

// Endpoint child elements are normalized to the connection's existing attributes
// so layout and routing share one endpoint representation.
fn normalize_connection_endpoints(mut node ast.Node) ! {
	if node.tag == 'connection' {
		for endpoint_name in ['src', 'dst'] {
			mut endpoint_index := -1
			for index, child in node.children {
				if child.tag != endpoint_name {
					continue
				}
				if endpoint_index >= 0 {
					return error('<connection> supports at most one <${endpoint_name}> child')
				}
				endpoint_index = index
			}
			if endpoint_index < 0 {
				continue
			}
			if node.attr(endpoint_name) != '' {
				return error('use either the ${endpoint_name} attribute or <${endpoint_name}> child')
			}
			endpoint := node.children[endpoint_index]
			node.attrs[endpoint_name] = connection_endpoint_reference(endpoint)!
			for field in ['side', 'anchor'] {
				value := endpoint.attr(field)
				if value == '' {
					continue
				}
				attribute_name := '${endpoint_name}-${field}'
				if node.attr(attribute_name) != '' {
					return error('use either ${attribute_name} or <${endpoint_name} ${field}="...">')
				}
				node.attrs[attribute_name] = value
			}
		}
	}
	for mut child in node.children {
		normalize_connection_endpoints(mut child)!
	}
}

fn connection_endpoint_reference(endpoint ast.Node) !string {
	mut reference_attribute := ''
	mut reference_value := ''
	for name in ['id', 'ref', 'name', 'target'] {
		value := endpoint.attr(name)
		if value == '' {
			continue
		}
		if reference_attribute != '' {
			return error('<${endpoint.tag}> accepts only one of id, ref, name, or target')
		}
		reference_attribute = name
		reference_value = value
	}
	text := endpoint.text.trim_space()
	if text != '' && reference_attribute != '' {
		return error('<${endpoint.tag}> must use either text or an endpoint reference attribute')
	}
	reference := if text != '' { text } else { reference_value }
	if reference == '' {
		return error('<${endpoint.tag}> requires text or an id, ref, name, or target attribute')
	}
	return reference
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
