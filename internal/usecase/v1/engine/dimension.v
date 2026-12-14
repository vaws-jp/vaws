module engine

import internal.config
import strconv
import math

fn dimension(value string, fallback f64, label string, settings config.Settings) !f64 {
	if value == '' {
		return fallback
	}
	parsed := strconv.atof64(value) or { return error('${label} must be a number') }
	if !(parsed >= 0) || parsed > settings.max_dimension {
		return error('${label} must be between 0 and ${settings.max_dimension}')
	}
	return parsed
}

fn signed_dimension(value string, label string, settings config.Settings) !f64 {
	if value == '' {
		return 0
	}
	parsed := strconv.atof64(value) or { return error('${label} must be a number') }
	if math.abs(parsed) > settings.max_dimension {
		return error('${label} must be between -${settings.max_dimension} and ${settings.max_dimension}')
	}
	return parsed
}

fn class_spacing(class string, prefix string) string {
	marker := '${prefix}-'
	for token in class.split(' ') {
		if !token.starts_with(marker) {
			continue
		}
		spacing := strconv.atoi(token.all_after(marker)) or {
			logger := config.load().logger()
			logger.warn('IUVEDCS0001', token)
			return ''
		}
		if spacing < 0 || spacing > 12 {
			logger := config.load().logger()
			logger.warn('IUVEDCS0002', token)
			return ''
		}
		return f64(spacing * 4).str()
	}
	return ''
}

fn display_item_label(id string, name string) string {
	abbreviation := item_abbreviation(id)
	if abbreviation != '' {
		return abbreviation
	}
	return remove_vendor_prefix(name)
}

fn item_abbreviation(id string) string {
	return match id {
		'13' { 'Lambda' }
		'27' { 'EC2' }
		'110' { 'Aurora' }
		'112' { 'DDB' }
		'113' { 'EC' }
		'117' { 'RDS' }
		'216' { 'IAM' }
		'222' { 'SM' }
		'227' { 'WAF' }
		'441' { 'CP' }
		'547' { 'ECS' }
		'548' { 'EKS' }
		'604' { 'CW' }
		'705' { 'SNS' }
		'706' { 'SQS' }
		'1020' { 'S3' }
		'1178' { 'CF' }
		'1179' { 'R53' }
		'1182' { 'ELB' }
		'1579' { 'VPC Endpoints' }
		'1581' { 'IGW' }
		'1582' { 'NATGW' }
		'1580' { 'VPC Flow Logs' }
		'1685' { 'Elastic Container Service Task' }
		else { '' }
	}
}

fn remove_vendor_prefix(name string) string {
	if name.starts_with('Amazon ') {
		return name[7..]
	}
	if name.starts_with('AWS ') {
		return name[4..]
	}
	return name
}

fn safe_color(value string, fallback string) string {
	if value == '' {
		return fallback
	}
	if value.starts_with('#') && value.len in [4, 7, 9] {
		for ch in value[1..] {
			if !ch.is_hex_digit() {
				logger := config.load().logger()
				logger.warn('IUVEDSC0001', value)
				return fallback
			}
		}
		return value
	}
	if value in ['none', 'white', 'black', 'red', 'blue', 'green', 'transparent'] {
		return value
	}
	logger := config.load().logger()
	logger.warn('IUVEDSC0002', value)
	return fallback
}
