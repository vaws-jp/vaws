module config

import internal.global

pub interface Configuration {
	assets_directory() string
	theme_name() string
	logger() global.LoggerInterface
	settings() Settings
}

struct Config {
	logger global.LoggerInterface
}

pub fn load() Configuration {
	return Config{
		logger: global.init_logger()
	}
}

pub fn (rcvr Config) assets_directory() string {
	return load_settings().default_assets_dir
}

pub fn (rcvr Config) theme_name() string {
	return load_settings().default_theme_name
}

pub fn (rcvr Config) logger() global.LoggerInterface {
	return rcvr.logger
}

pub fn (rcvr Config) settings() Settings {
	return load_settings()
}
