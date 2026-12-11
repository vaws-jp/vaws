module config

import internal.global

pub interface Configuration {
	assets_directory() string
	theme_name() string
	logger() global.LoggerInterface
}

struct Config {
	assets_dir    string = default_assets_dir
	default_theme string = default_theme_name
	logger        global.LoggerInterface
}

pub fn load() Configuration {
	return Config{
		logger: global.init_logger()
	}
}

pub fn (rcvr Config) assets_directory() string {
	return rcvr.assets_dir
}

pub fn (rcvr Config) theme_name() string {
	return rcvr.default_theme
}

pub fn (rcvr Config) logger() global.LoggerInterface {
	return rcvr.logger
}
