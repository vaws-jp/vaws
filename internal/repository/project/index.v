module project

import os
import internal.entity

pub fn scan(root string) !entity.ProjectIndex {
	if !os.is_dir(root) {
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
	return entity.ProjectIndex{
		root:  root
		files: files
	}
}
