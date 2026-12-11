module engine

import encoding.xml
import internal.entity
import internal.global

fn parse_document_with_logger(source string, logger global.LoggerInterface) !entity.Document {
	logger.debug('IUVEPPDWL0001', 'bytes=${source.len}')
	xml_source := with_xml_prolog_if_needed(source)
	parsed := xml.XMLDocument.from_string(xml_source) or {
		logger.error('IUVEPPDWL0002', err.msg())
		return error('invalid XML: ${err}')
	}
	root := to_node(parsed.root)
	validate_document_root(root) or {
		logger.error('IUVEPPDWL0003', err.msg())
		return err
	}
	logger.debug('IUVEPPDWL0004', 'root=${root.tag}')
	return entity.Document{
		root:        root
		legacy_root: root.tag !in ['vaws', 'xaligo']
	}
}

fn with_xml_prolog_if_needed(source string) string {
	// encoding/xml expects an XML declaration before comments in the prolog.
	// XML declarations are optional, so add one only for documents that start
	// with a comment to keep valid comment-first XML parseable.
	return if source.trim_space().starts_with('<!--') {
		'<?xml version="1.0"?>\n${source}'
	} else {
		source
	}
}

fn validate_document_root(root entity.Node) ! {
	if root.tag !in ['vaws', 'xaligo', 'frame', 'frames'] {
		return error('root must be <vaws>, <xaligo>, <frame>, or <frames>; got <${root.tag}>')
	}
	if root.tag in ['vaws', 'xaligo'] {
		version := root.attr('version')
		if version != '' && version !in ['1', '1.0', '2', '2.0'] {
			return error('this V port supports XML language versions 1 and 2; got ${version}')
		}
	} else if root.attr('version') in ['2', '2.0'] {
		return error('XML language version 2 requires a <vaws> or <xaligo> root')
	}
}

fn to_node(raw xml.XMLNode) entity.Node {
	mut node := entity.Node{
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

fn append_xml_children(children []xml.XMLNodeContents, mut node entity.Node) {
	for child in children {
		match child {
			xml.XMLNode {
				node.children << to_node(child)
			}
			string {
				node.text += xml.unescape_text(child) or { child }
			}
			xml.XMLCData {
				node.text += child.text
			}
			else {}
		}
	}
}
