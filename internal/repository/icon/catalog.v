module icon

import internal.config
import internal.entity

pub interface IconRepository {
	search(query string) []entity.IconEntry
}

struct ICON_REPOSITORY {
	config config.Configuration
}

pub fn init_icon_repository(cfg config.Configuration) IconRepository {
	return ICON_REPOSITORY{
		config: cfg
	}
}

pub fn (rcvr ICON_REPOSITORY) search(query string) []entity.IconEntry {
	rcvr.config.logger().debug('IRICS0001', 'query=${query}')
	normalized := query.to_lower_ascii()
	catalog := config.asset_catalog_with_config(rcvr.config).service_icons
	mut ids := catalog.keys()
	ids.sort()
	mut matches := []entity.IconEntry{}
	for id in ids {
		name := catalog[id].name
		if normalized == '' || id == normalized || name.to_lower_ascii().contains(normalized) {
			matches << entity.IconEntry{
				id:   id
				name: name
			}
		}
	}
	return matches
}
