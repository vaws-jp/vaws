module project

import internal.config
import os
import internal.entity.response

pub interface ProjectRepository {
	scan(root string) !response.ProjectIndex
}

struct PROJECT_REPOSITORY {
	config config.Configuration
}

pub fn init_project_repository(cfg config.Configuration) ProjectRepository {
	return PROJECT_REPOSITORY{
		config: cfg
	}
}

pub fn (rcvr PROJECT_REPOSITORY) scan(root string) !response.ProjectIndex {
	logger := rcvr.config.logger()
	logger.debug('IRPIS0001', root)
	if !os.is_dir(root) {
		logger.warn('IRPIS0002', root)
		return error('project directory does not exist: ${root}')
	}
	mut files := []string{}
	mut ref := &files
	os.walk(root, fn [root, mut ref] (path string) {
		if os.is_file(path) && os.file_ext(path) in ['.xml', '.md'] {
			ref << path.all_after(root + os.path_separator)
		}
	})
	files.sort()
	logger.debug('IRPIS0003', 'files=${files.len}')
	return response.ProjectIndex{
		root:  root
		files: files
	}
}
