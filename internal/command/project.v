module command

import internal.config
import os

pub interface ProjectInitializer {
	init_project(directory string) !
}

struct PROJECT_INITIALIZER {
	config config.Configuration
}

pub fn init_project_initializer(cfg config.Configuration) ProjectInitializer {
	return PROJECT_INITIALIZER{
		config: cfg
	}
}

pub fn (rcvr PROJECT_INITIALIZER) init_project(directory string) ! {
	logger := rcvr.config.logger()
	os.mkdir_all(directory)!
	sample_path := os.join_path(directory, 'sample.xml')
	if os.exists(sample_path) {
		logger.warn('ICPIP0001', sample_path)
		return error('refusing to overwrite ${sample_path}')
	}
	sample := '<vaws version="1">\n  <data />\n  <frames>\n    <frame id="overview" width="960" height="540">\n      <container layout="vertical" gap="20">\n        <rectangle id="api" title="Public API" height="120" />\n        <rectangle id="database" title="Database" height="120" />\n        <connections>\n          <connection src="api" dst="database" kind="traffic" />\n        </connections>\n      </container>\n    </frame>\n  </frames>\n</vaws>\n'
	os.write_file(sample_path, sample)!
}
