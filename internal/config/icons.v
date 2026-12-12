module config

import internal.entity
import internal.global

const service_icon_data = $embed_file('../../etc/vaws/service-icons.tsv')
const group_style_data = $embed_file('../../etc/vaws/group-styles.tsv')
const supplemental_icon_data = $embed_file('../../etc/vaws/supplemental-icons.tsv')

pub fn asset_catalog_with_config(cfg Configuration) entity.AssetCatalog {
	logger := cfg.logger()
	mut service_icons := load_service_icons(service_icon_data.to_string(), logger)
	supplemental_icons := load_service_icons(supplemental_icon_data.to_string(), logger)
	for id, icon in supplemental_icons {
		service_icons[id] = icon
	}
	group_styles := load_group_styles(logger)
	logger.debug('ICIACWC0001', 'service_icons=${service_icons.len} group_styles=${group_styles.len}')
	return entity.AssetCatalog{
		service_icons: service_icons
		group_styles:  group_styles
	}
}

fn load_service_icons(data string, logger global.LoggerInterface) map[string]entity.ServiceIcon {
	mut service_icons := map[string]entity.ServiceIcon{}
	for line_number, line in data.split_into_lines() {
		fields := line.split('\t')
		if fields.len >= 3 && fields[0] != '' {
			service_icons[fields[0]] = entity.ServiceIcon{
				name:     fields[1]
				data_uri: fields[2]
			}
		} else if line != '' {
			logger.warn('ICILSI0001', 'service icon row ${line_number + 1}')
		}
	}
	return service_icons
}

fn load_group_styles(logger global.LoggerInterface) map[string]entity.GroupStyle {
	mut group_styles := map[string]entity.GroupStyle{}
	for line_number, line in group_style_data.to_string().split_into_lines() {
		fields := line.split('\t')
		if fields.len >= 3 && fields[0] != '' {
			group_styles[fields[0]] = entity.GroupStyle{
				stroke:     fields[1]
				line_style: fields[2]
				icon_data:  if fields.len > 3 { fields[3] } else { '' }
			}
		} else if line != '' {
			logger.warn('ICILGS0001', 'group style row ${line_number + 1}')
		}
	}
	return group_styles
}
