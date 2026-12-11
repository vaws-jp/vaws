module global

import json
import os
import strings
import time

pub enum LogLevel {
	debug
	info
	warn
	error
	fatal
}

pub struct LoggerConfig {
pub:
	component  string   = 'vaws'
	service    string   = 'vaws'
	level      LogLevel = .info
	structured bool
	output     string = 'stderr'
}

struct LogEntry {
pub:
	timestamp string
	level     string
	code      string
	component string
	service   string
	message   string
	fields    map[string]string
	error     string
}

pub interface LoggerInterface {
	debug(code string, optional_message ...string)
	debug_fields(code string, optional_message string, fields ...map[string]string)
	info(code string, optional_message ...string)
	warn(code string, optional_message ...string)
	warn_fields(code string, optional_message string, fields ...map[string]string)
	error(code string, optional_message ...string)
	error_fields(code string, optional_message string, fields ...map[string]string)
	fatal(code string, optional_message ...string)
}

struct Logger {
	config LoggerConfig
}

pub fn init_logger() LoggerInterface {
	return init_logger_with_config(LoggerConfig{
		level:      parse_level(os.getenv('VAWS_LOG_LEVEL'))
		structured: os.getenv('VAWS_LOG_FORMAT').to_lower_ascii() == 'json'
		output:     normalized_log_output(os.getenv('VAWS_LOG_OUTPUT'))
	})
}

pub fn init_logger_with_config(config LoggerConfig) LoggerInterface {
	return Logger{
		config: config
	}
}

fn parse_level(value string) LogLevel {
	return match value.to_lower_ascii() {
		'debug' { .debug }
		'warn', 'warning' { .warn }
		'error' { .error }
		'fatal' { .fatal }
		else { .info }
	}
}

fn normalized_log_output(output string) string {
	if output == '' {
		return 'stderr'
	}
	return output
}

pub fn (rcvr Logger) debug(code string, optional_message ...string) {
	rcvr.log(.debug, code, first_optional_message(optional_message), map[string]string{})
}

pub fn (rcvr Logger) debug_fields(code string, optional_message string,
	fields ...map[string]string) {
	rcvr.log(.debug, code, optional_message, first_log_fields(fields))
}

pub fn (rcvr Logger) info(code string, optional_message ...string) {
	rcvr.log(.info, code, first_optional_message(optional_message), map[string]string{})
}

pub fn (rcvr Logger) warn(code string, optional_message ...string) {
	rcvr.log(.warn, code, first_optional_message(optional_message), map[string]string{})
}

pub fn (rcvr Logger) warn_fields(code string, optional_message string,
	fields ...map[string]string) {
	rcvr.log(.warn, code, optional_message, first_log_fields(fields))
}

pub fn (rcvr Logger) error(code string, optional_message ...string) {
	rcvr.log(.error, code, first_optional_message(optional_message), map[string]string{})
}

pub fn (rcvr Logger) error_fields(code string, optional_message string,
	fields ...map[string]string) {
	rcvr.log(.error, code, optional_message, first_log_fields(fields))
}

pub fn (rcvr Logger) fatal(code string, optional_message ...string) {
	rcvr.log(.fatal, code, first_optional_message(optional_message), map[string]string{})
	exit(1)
}

fn first_optional_message(messages []string) string {
	if messages.len > 0 {
		return messages[0]
	}
	return ''
}

fn first_log_fields(fields []map[string]string) map[string]string {
	if fields.len > 0 {
		return fields[0]
	}
	return map[string]string{}
}

fn (rcvr Logger) log(level LogLevel, code string, optional_message string,
	fields map[string]string) {
	if int(level) < int(rcvr.config.level) {
		return
	}
	message_text := if code in mcodes {
		mcodes[code]
	} else {
		'Unknown message code'
	}
	message := if optional_message == '' {
		message_text
	} else {
		'${message_text}: ${optional_message}'
	}
	error_detail := if level in [.error, .fatal] { optional_message } else { '' }
	entry := LogEntry{
		timestamp: time.now().as_utc().format_rfc3339_nano()
		level:     level.label()
		code:      code
		component: rcvr.config.component
		service:   rcvr.config.service
		message:   message
		fields:    fields
		error:     error_detail
	}
	mut line := ''
	if rcvr.config.structured {
		line = json.encode(entry)
	} else {
		line = '[${entry.timestamp}] [${entry.level}] [${padded_code(code)}] [${entry.component}/${entry.service}] ${entry.message}'
	}
	rcvr.write(line)
}

fn (rcvr LogLevel) label() string {
	return match rcvr {
		.debug { 'DEBUG' }
		.info { 'INFO' }
		.warn { 'WARN' }
		.error { 'ERROR' }
		.fatal { 'FATAL' }
	}
}

fn (rcvr Logger) write(line string) {
	if rcvr.config.output == 'stdout' {
		println(line)
		return
	}
	if rcvr.config.output == 'stderr' {
		eprintln(line)
		return
	}
	mut file := os.open_file(rcvr.config.output, 'a') or {
		code := 'IGLW0001'
		eprintln('[ERROR] [${padded_code(code)}] ${mcodes[code]}: `${rcvr.config.output}`: ${err}')
		return
	}
	file.write_string('${line}\n') or {
		code := 'IGLW0002'
		eprintln('[ERROR] [${padded_code(code)}] ${mcodes[code]}: `${rcvr.config.output}`: ${err}')
		file.close()
		return
	}
	file.close()
}

fn padded_code(code string) string {
	max_length := 7
	if code.len >= max_length {
		return code
	}
	return code + strings.repeat(` `, max_length - code.len)
}
