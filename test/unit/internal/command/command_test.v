module internal_tests

import os
import internal.config
import internal.command

fn test_version_string_comes_from_version_file() {
	version := os.read_file('VERSION') or {
		assert false, err.msg()
		return
	}
	trimmed_version := version.trim_space()
	version_parts := trimmed_version.split('.')
	assert version_parts.len == 3
	for part in version_parts {
		assert part.len > 0
		assert part.bytes().all(it.is_digit())
	}
	app := command.init_application(config.load())
	assert app.version_string() == 'vaws ${trimmed_version}'
}

fn test_help_mentions_vaws() {
	app := command.init_application(config.load())
	assert app.help_text().contains('vaws')
}

fn test_generated_help_lists_top_level_commands() {
	app := command.init_application(config.load())
	help := app.help_text()
	assert help.contains('render')
	assert help.contains('validate')
	assert help.contains('icon')
}
