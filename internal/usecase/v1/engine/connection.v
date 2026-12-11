module engine

import internal.config
import internal.entity

fn layout_connections(frame entity.Node, mut plan entity.Plan) ! {
	logger := config.load().logger()
	mut context := entity.ConnectionContext{
		theme:   plan.theme
		centers: map[string]entity.Point{}
		bounds:  map[string]entity.Bounds{}
		ports:   map[string]bool{}
	}
	index_plan_endpoints(plan, mut context)
	mut connections := []entity.Node{}
	collect_connections(frame, mut connections)
	context.connections = connections
	mut connection_index := 0
	for connection in connections {
		if connection.tag == 'line' {
			logger.debug('IUVECLC0001', connection.attr('id'))
			append_direct_line(connection, mut plan)!
			continue
		}
		connection_index++
		logger.debug('IUVECLC0002', '${connection.attr('src')} -> ${connection.attr('dst')}')
		context.connection = connection
		context.index = connection_index
		append_routed_connection(mut context, mut plan)!
	}
}

fn index_plan_endpoints(plan entity.Plan, mut context entity.ConnectionContext) {
	for op in plan.ops {
		if op.id == '' {
			continue
		}
		if op.kind in ['rect', 'ellipse', 'item', 'group'] {
			center := entity.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			context.centers[op.id] = center
			context.bounds[op.id] = entity.Bounds{
				x:      op.x
				y:      op.y
				width:  op.width
				height: op.height
			}
			if op.endpoint_alias != '' {
				context.centers[op.endpoint_alias] = center
				context.bounds[op.endpoint_alias] = context.bounds[op.id]
			}
		} else if op.kind == 'port' {
			context.centers[op.id] = entity.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			context.ports[op.id] = true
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

fn append_routed_connection(mut context entity.ConnectionContext, mut plan entity.Plan) ! {
	connection := context.connection
	context.source_id = endpoint_id(connection.attr('src'))
	context.target_id = endpoint_id(connection.attr('dst'))
	if context.source_id !in context.centers {
		return error('connection source `${context.source_id}` was not found')
	}
	if context.target_id !in context.centers {
		return error('connection destination `${context.target_id}` was not found')
	}
	context.source = resolve_connection_endpoint(context, true)!
	context.target = resolve_connection_endpoint(context, false)!
	context.kind = validated_connection_kind(connection)!
	context.stroke_style = connection_stroke_style(connection)!
	context.points = routed_connection_points(context, plan)!
	plan.ops << routed_connection_op(context)!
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

fn routed_connection_points(route entity.ConnectionContext, plan entity.Plan) ![]entity.Point {
	logger := config.load().logger()
	mut route_ctx := entity.RouteContext{
		source:       route.source
		target:       route.target
		ops:          plan.ops
		source_id:    route.source_id
		target_id:    route.target_id
		frame_bounds: entity.Bounds{
			width:  plan.width
			height: plan.height
		}
		grid:         dimension(route.connection.attr('grid'), config.default_connection_grid,
			'connection grid')!
	}
	mut points := orthogonal_route_points(mut route_ctx)
	if route.kind == 'traffic'
		&& has_matching_route(route.connections, route.source_id, route.target_id) {
		logger.debug('IUVECRCP0001', 'offsetting duplicate route ${route.source_id} -> ${route.target_id}')
		points = offset_route_points(points, config.default_traffic_offset)
	}
	return points
}

fn routed_connection_op(route entity.ConnectionContext) !entity.DrawOp {
	connection := route.connection
	return entity.DrawOp{
		kind:         'line'
		id:           connection.attr('id')
		label:        if connection.attr('label') != '' {
			connection.attr('label')
		} else {
			connection_label(route.index)
		}
		x:            route.source.x
		y:            route.source.y
		x2:           route.target.x
		y2:           route.target.y
		points:       route.points
		stroke:       safe_color(connection.attr('color'), if route.theme == 'dark' {
			'#98A2B3'
		} else {
			'#475467'
		})
		style:        route.stroke_style
		arrowhead:    route.kind != 'route'
		stroke_width: dimension(connection.attr('stroke-width'), dimension(connection.attr('width'),
			config.default_connection_stroke_width, 'connection width')!, 'connection stroke width')!
	}
}

fn resolve_connection_endpoint(ctx entity.ConnectionContext, is_source bool) !entity.Point {
	id := if is_source { ctx.source_id } else { ctx.target_id }
	other_id := if is_source { ctx.target_id } else { ctx.source_id }
	role := if is_source { 'source' } else { 'destination' }
	side_attr := if is_source { 'src-side' } else { 'dst-side' }
	anchor_attr := if is_source { 'src-anchor' } else { 'dst-anchor' }
	center := ctx.centers[id] or { return error('connection ${role} `${id}` was not found') }
	other := ctx.centers[other_id] or {
		return error('connection ${role} `${other_id}` was not found')
	}
	if id in ctx.ports {
		return center
	}
	box := ctx.bounds[id] or { return error('connection ${role} `${id}` has no bounds') }
	return connection_point(box, ctx.connection.attr(side_attr), ctx.connection.attr(anchor_attr),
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
