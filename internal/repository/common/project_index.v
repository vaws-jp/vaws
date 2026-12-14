module common

import internal.config
import os
import internal.entity.response

pub interface ProjectIndexRepository {
	scan(root string) !response.ProjectIndex
}

struct PROJECT_INDEX_REPOSITORY {
	config config.Configuration
}

pub fn init_project_index_repository(cfg config.Configuration) ProjectIndexRepository {
	return PROJECT_INDEX_REPOSITORY{
		config: cfg
	}
}

pub fn (rcvr PROJECT_INDEX_REPOSITORY) scan(root string) !response.ProjectIndex {
	logger := rcvr.config.logger()
	logger.debug('IRCPIS0001', root)
	if !os.is_dir(root) {
		logger.warn('IRCPIS0002', root)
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
	logger.debug('IRCPIS0003', 'files=${files.len}')
	return response.ProjectIndex{
		root:  root
		files: files
	}
}
