module config

import internal.global
import internal.entity.model.common

const service_icon_data = $embed_file('../../etc/vaws/service-icons.tsv')
const group_style_data = $embed_file('../../etc/vaws/group-styles.tsv')
const supplemental_icon_data = $embed_file('../../etc/vaws/supplemental-icons.tsv')

pub fn asset_catalog_with_config(cfg Configuration) common.AssetCatalog {
	logger := cfg.logger()
	mut service_icons := load_service_icons(service_icon_data.to_string(), logger)
	supplemental_icons := load_service_icons(supplemental_icon_data.to_string(), logger)
	for id, icon in supplemental_icons {
		service_icons[id] = icon
	}
	group_styles := load_group_styles(logger)
	logger.debug('ICIACWC0001', 'service_icons=${service_icons.len} group_styles=${group_styles.len}')
	return common.AssetCatalog{
		service_icons: service_icons
		group_styles:  group_styles
	}
}

fn load_service_icons(data string, logger global.LoggerInterface) map[string]common.ServiceIcon {
	mut service_icons := map[string]common.ServiceIcon{}
	for line_number, line in data.split_into_lines() {
		fields := line.split('\t')
		if fields.len >= 3 && fields[0] != '' {
			service_icons[fields[0]] = common.ServiceIcon{
				name:     fields[1]
				data_uri: fields[2]
			}
		} else if line != '' {
			logger.warn('ICILSI0001', 'service icon row ${line_number + 1}')
		}
	}
	return service_icons
}

pub fn is_group_tag(tag string) bool {
	if tag in ['group', 'generic-group'] { return true }
	for line in group_style_data.to_string().split_into_lines() {
		if line.starts_with(tag + '\t') { return true }
	}
	return false
}

fn load_group_styles(logger global.LoggerInterface) map[string]common.GroupStyle {
	mut group_styles := map[string]common.GroupStyle{}
	for line_number, line in group_style_data.to_string().split_into_lines() {
		fields := line.split('\t')
		if fields.len >= 3 && fields[0] != '' {
			group_styles[fields[0]] = common.GroupStyle{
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
