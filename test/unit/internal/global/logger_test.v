module internal_tests

import internal.global
import os

fn test_logger_filters_below_configured_level_and_writes_structured_entries() {
	path := os.join_path(os.temp_dir(), 'vaws-logger-test-${os.getpid()}.log')
	os.rm(path) or {}
	mut logger := global.init_logger_with_config(global.LoggerConfig{
		component:  'test'
		service:    'unit'
		level:      .warn
		structured: true
		output:     path
	})
	logger.info('ICEEI0001', 'ignored')
	logger.warn_fields('ICPIP0001', 'sample.xml', {
		'path': 'sample.xml'
	})
	logger.warn('CMM0001')
	content := os.read_file(path)!
	os.rm(path)!
	assert !content.contains('ICEEI0001')
	assert content.contains('"level":"WARN"')
	assert content.contains('"code":"ICPIP0001"')
	assert content.contains('Project initialization refused to overwrite an existing file: sample.xml')
	assert content.contains('"code":"CMM0001"')
	assert content.contains('"message":"Application started"')
	assert content.contains('"component":"test"')
	assert content.contains('"service":"unit"')
	assert content.contains('"path":"sample.xml"')
}

fn test_mcode_formats_stable_code_and_message() {
	assert global.mcodes['CMM0001'] == 'Application started'
}

fn test_mcode_registry_is_indexed_by_code() {
	assert global.mcodes.len == 106
	assert global.mcodes['CMM0001'] == 'Application started'
	assert global.mcodes['ICDDF0001'] == 'Diagram comparison started'
	assert global.mcodes['IUVERORP0002'] == 'Simple route avoids all obstacles'
}
