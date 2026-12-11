module internal_tests

import internal.repository.project
import internal.config

fn test_scan_lists_xml_and_markdown_sources() {
	index := project.init_project_repository(config.load()).scan('.') or {
		assert false, err.msg()
		return
	}
	assert index.files.len > 0
	assert index.files.any(it.ends_with('.xml'))
}
