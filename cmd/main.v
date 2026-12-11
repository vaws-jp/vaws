module main

import internal.command
import internal.config
import os

fn main() {
	cfg := config.load()
	logger := cfg.logger()
	args := os.args[1..].join(' ')
	logger.info('CMM0001', args)
	app := command.init_application(cfg)
	app.run(os.args[1..]) or {
		logger.error_fields('CMM0002', err.msg(), {
			'args': args
		})
		eprintln('vaws: ${err}')
		exit(1)
	}
}
