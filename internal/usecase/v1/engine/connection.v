module engine

import internal.config
import internal.entity

fn layout_connections(frame entity.Node, mut plan entity.Plan) ! {
	logger := config.load().logger()
	mut centers := map[string]entity.Point{}
	mut bounds := map[string]entity.Bounds{}
	mut ports := map[string]bool{}
	index_plan_endpoints(plan, mut centers, mut bounds, mut ports)
	mut connections := []entity.Node{}
	collect_connections(frame, mut connections)
	mut connection_index := 0
	for connection in connections {
		if connection.tag == 'line' {
			logger.debug('IUVECLC0001', connection.attr('id'))
			append_direct_line(connection, mut plan)!
			continue
		}
		connection_index++
		logger.debug('IUVECLC0002', '${connection.attr('src')} -> ${connection.attr('dst')}')
		append_routed_connection(connection, connection_index, connections, centers, bounds,
			ports, mut plan)!
	}
}

fn index_plan_endpoints(plan entity.Plan, mut centers map[string]entity.Point,
	mut bounds map[string]entity.Bounds, mut ports map[string]bool) {
	for op in plan.ops {
		if op.id == '' {
			continue
		}
		if op.kind in ['rect', 'ellipse', 'item', 'group'] {
			center := entity.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			centers[op.id] = center
			bounds[op.id] = entity.Bounds{
				x:      op.x
				y:      op.y
				width:  op.width
				height: op.height
			}
			if op.endpoint_alias != '' {
				centers[op.endpoint_alias] = center
				bounds[op.endpoint_alias] = bounds[op.id]
			}
		} else if op.kind == 'port' {
			centers[op.id] = entity.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			ports[op.id] = true
		}
	}
}

fn append_direct_line(connection entity.Node, mut plan entity.Plan) ! {
	logger := config.load().logger()
	x1 := dimension(connection.attr('x1'), dimension(connection.attr('x'), 0, 'line x')!,
		'line x1')!
	y1 := dimension(connection.attr('y1'), dimension(connection.attr('y'), 0, 'line y')!,
		'line y1')!
	x2 := dimension(connection.attr('x2'), 0, 'line x2')!
	y2 := dimension(connection.attr('y2'), 0, 'line y2')!
	style := connection.attr('stroke-style')
	if style != '' && style !in ['solid', 'dashed', 'dotted'] {
		logger.warn('IUVECADL0001', 'stroke-style=${style}')
		return error('unsupported line stroke-style `${style}`')
	}
	plan.ops << entity.DrawOp{
		kind:         'line'
		x:            x1
		y:            y1
		x2:           x2
		y2:           y2
		points:       [
			entity.Point{
				x: x1
				y: y1
			},
			entity.Point{
				x: x2
				y: y2
			},
		]
		stroke:       safe_color(connection.attr('color'), '#475467')
		style:        if style != '' { style } else { 'solid' }
		arrowhead:    connection.attr('kind') == 'traffic'
		stroke_width: dimension(connection.attr('stroke-width'), config.default_line_stroke_width,
			'line stroke width')!
	}
}

fn append_routed_connection(connection entity.Node, index int, connections []entity.Node,
	centers map[string]entity.Point, bounds map[string]entity.Bounds, ports map[string]bool,
	mut plan entity.Plan) ! {
	src := endpoint_id(connection.attr('src'))
	dst := endpoint_id(connection.attr('dst'))
	source_center := centers[src] or { return error('connection source `${src}` was not found') }
	target_center := centers[dst] or {
		return error('connection destination `${dst}` was not found')
	}
	source := resolve_connection_endpoint(connection, src, 'source', 'src-side', 'src-anchor',
		target_center, centers, bounds, ports)!
	target := resolve_connection_endpoint(connection, dst, 'destination', 'dst-side',
		'dst-anchor', source_center, centers, bounds, ports)!
	kind := validated_connection_kind(connection)!
	stroke_style := connection_stroke_style(connection)!
	points := routed_connection_points(connection, kind, connections, src, dst, source,
		target, plan)!
	plan.ops << routed_connection_op(connection, index, kind, stroke_style, source, target,
		points, plan.theme)!
}

fn validated_connection_kind(connection entity.Node) !string {
	logger := config.load().logger()
	kind := connection.attr('kind')
	if kind !in ['', 'connection', 'route', 'traffic'] {
		logger.warn('IUVECVCK0001', 'kind=${kind}')
		return error('unsupported connection kind `${kind}`')
	}
	return kind
}

fn connection_stroke_style(connection entity.Node) !string {
	logger := config.load().logger()
	stroke_style := if connection.attr('stroke-style') != '' {
		connection.attr('stroke-style')
	} else {
		'solid'
	}
	if stroke_style !in ['solid', 'dashed', 'dotted'] {
		logger.warn('IUVECCSS0001', 'stroke-style=${stroke_style}')
		return error('unsupported connection stroke-style `${stroke_style}`')
	}
	return stroke_style
}

fn routed_connection_points(connection entity.Node, kind string, connections []entity.Node,
	src string, dst string, source entity.Point, target entity.Point, plan entity.Plan) ![]entity.Point {
	logger := config.load().logger()
	mut points := orthogonal_route_points(source, target, plan.ops, src, dst, plan.width,
		plan.height, dimension(connection.attr('grid'), config.default_connection_grid,
		'connection grid')!)
	if kind == 'traffic' && has_matching_route(connections, src, dst) {
		logger.debug('IUVECRCP0001', 'offsetting duplicate route ${src} -> ${dst}')
		points = offset_route_points(points, config.default_traffic_offset)
	}
	return points
}

fn routed_connection_op(connection entity.Node, index int, kind string, stroke_style string,
	source entity.Point, target entity.Point, points []entity.Point, theme string) !entity.DrawOp {
	return entity.DrawOp{
		kind:         'line'
		id:           connection.attr('id')
		label:        if connection.attr('label') != '' {
			connection.attr('label')
		} else {
			connection_label(index)
		}
		x:            source.x
		y:            source.y
		x2:           target.x
		y2:           target.y
		points:       points
		stroke:       safe_color(connection.attr('color'), if theme == 'dark' {
			'#98A2B3'
		} else {
			'#475467'
		})
		style:        stroke_style
		arrowhead:    kind != 'route'
		stroke_width: dimension(connection.attr('stroke-width'), dimension(connection.attr('width'),
			config.default_connection_stroke_width, 'connection width')!, 'connection stroke width')!
	}
}

fn resolve_connection_endpoint(connection entity.Node, id string, role string, side_attribute string,
	anchor_attribute string, other entity.Point, centers map[string]entity.Point,
	bounds map[string]entity.Bounds, ports map[string]bool) !entity.Point {
	center := centers[id] or { return error('connection ${role} `${id}` was not found') }
	if id in ports {
		return center
	}
	box := bounds[id] or { return error('connection ${role} `${id}` has no bounds') }
	return connection_point(box, connection.attr(side_attribute), connection.attr(anchor_attribute),
		other)
}

fn connection_label(index int) string {
	return if index < 10 { 'L0${index}' } else { 'L${index}' }
}

fn collect_connections(node entity.Node, mut connections []entity.Node) {
	if node.tag in ['connection', 'line'] {
		connections << node
		return
	}
	for child in node.children {
		collect_connections(child, mut connections)
	}
}

fn endpoint_id(reference string) string {
	return reference.all_after_last('.')
}
