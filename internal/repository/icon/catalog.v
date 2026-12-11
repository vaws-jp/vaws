module icon

import internal.config
import internal.entity

pub fn search(query string) []entity.IconEntry {
	normalized := query.to_lower_ascii()
	catalog := config.asset_catalog().service_icons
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
