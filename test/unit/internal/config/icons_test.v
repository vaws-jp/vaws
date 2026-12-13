module internal_tests

import internal.config

fn test_embedded_aws_catalog_includes_service_and_group_icons() {
	catalog := config.asset_catalog_with_config(config.load())
	assert catalog.service_icons['13'].name == 'AWS Lambda'
	assert catalog.service_icons['13'].data_uri.starts_with('data:image/svg+xml;base64,')
	assert catalog.group_styles['aws-cloud'].icon_data.starts_with('data:image/svg+xml;base64,')
}

fn test_supplemental_icons_cover_upstream_v2_sample() {
	catalog := config.asset_catalog_with_config(config.load())
	assert catalog.service_icons['200025'].name == 'network_user'
	assert catalog.service_icons['200025'].data_uri.starts_with('data:image/svg+xml;base64,')
	assert catalog.service_icons['104764'].data_uri.starts_with('data:image/svg+xml;base64,')
	assert catalog.service_icons['1581'].data_uri.starts_with('data:image/svg+xml;base64,')
	assert catalog.service_icons['722'].name == 'EB'
}

fn test_network_resource_icons() {
	catalog := config.asset_catalog_with_config(config.load())
	for id, label in {
		'1592': 'ALB'
		'1595': 'NLB'
		'1759': 'Internet'
	} {
		assert catalog.service_icons[id].name == label
		assert catalog.service_icons[id].data_uri.starts_with('data:image/svg+xml;base64,')
	}
}
