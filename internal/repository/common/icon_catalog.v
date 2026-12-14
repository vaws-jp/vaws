module common

import internal.config
import internal.entity.response

pub interface IconCatalogRepository {
	search(query string) []response.IconEntry
}

struct ICON_CATALOG_REPOSITORY {
	config config.Configuration
}

pub fn init_icon_catalog_repository(cfg config.Configuration) IconCatalogRepository {
	return ICON_CATALOG_REPOSITORY{
		config: cfg
	}
}

pub fn (rcvr ICON_CATALOG_REPOSITORY) search(query string) []response.IconEntry {
	rcvr.config.logger().debug('IRCICS0001', 'query=${query}')
	normalized := query.to_lower_ascii()
	catalog := config.asset_catalog_with_config(rcvr.config).service_icons
	mut ids := catalog.keys()
	ids.sort()
	mut matches := []response.IconEntry{}
	for id in ids {
		name := catalog[id].name
		if normalized == '' || id == normalized || name.to_lower_ascii().contains(normalized) {
			matches << response.IconEntry{
				id:   id
				name: name
			}
		}
	}
	return matches
}
