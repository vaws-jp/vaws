module engine

import internal.config
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_connections(frame ast.Node, mut plan common.Plan) ! {
	logger := config.load().logger()
	mut context := request.ConnectionContext{
		theme:   plan.theme
		centers: map[string]common.Point{}
		bounds:  map[string]common.Bounds{}
		ports:   map[string]bool{}
	}
	index_plan_endpoints(plan, mut context)
	mut connections := []ast.Node{}
	collect_layered_connections(frame, 'default', mut connections)
	context.connections = connections
	mut connection_index := 0
	for connection in connections {
		first_op := plan.ops.len
		if connection.tag == 'line' {
			logger.debug('IUVECLC0001', connection.attr('id'))
			append_direct_line(connection, mut plan)!
		} else {
			connection_index++
			logger.debug('IUVECLC0002', '${connection.attr('src')} -> ${connection.attr('dst')}')
			context.connection = connection
			context.index = connection_index
			append_routed_connection(mut context, mut plan)!
		}
		display := analyze_display(connection)!
		for index in first_op .. plan.ops.len {
			plan.ops[index].layer_id = connection.attr('__layer_id')
			plan.ops[index].visible = display.visible
			plan.ops[index].opacity = display.opacity
			plan.ops[index].z_index = display.z_index
		}
	}
}

fn collect_layered_connections(node ast.Node, layer_id string, mut connections []ast.Node) {
	mut current_layer_id := layer_id
	if node.tag == 'layer' {
		current_layer_id = node.attr('id')
	}
	if node.tag in ['connection', 'line'] {
		mut connection := node
		connection.attrs = node.attrs.clone()
		connection.attrs['__layer_id'] = current_layer_id
		connections << connection
		return
	}
	for child in node.children {
		collect_layered_connections(child, current_layer_id, mut connections)
	}
}

fn index_plan_endpoints(plan common.Plan, mut context request.ConnectionContext) {
	for op in plan.ops {
		if op.id == '' {
			continue
		}
		if op.kind in ['rect', 'ellipse', 'item', 'group'] {
			center := common.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			context.centers[op.id] = center
			context.bounds[op.id] = common.Bounds{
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
			context.centers[op.id] = common.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			context.ports[op.id] = true
		}
	}
}

fn append_direct_line(connection ast.Node, mut plan common.Plan) ! {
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
	plan.ops << common.DrawOp{
		kind:         'line'
		x:            x1
		y:            y1
		x2:           x2
		y2:           y2
		points:       [
			common.Point{
				x: x1
				y: y1
			},
			common.Point{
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

fn append_routed_connection(mut context request.ConnectionContext, mut plan common.Plan) ! {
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

fn validated_connection_kind(connection ast.Node) !string {
	logger := config.load().logger()
	kind := connection.attr('kind')
	if kind !in ['', 'connection', 'route', 'traffic'] {
		logger.warn('IUVECVCK0001', 'kind=${kind}')
		return error('unsupported connection kind `${kind}`')
	}
	return kind
}

fn connection_stroke_style(connection ast.Node) !string {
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

fn routed_connection_points(route request.ConnectionContext, plan common.Plan) ![]common.Point {
	logger := config.load().logger()
	mut route_ctx := request.RouteContext{
		source:       route.source
		target:       route.target
		ops:          plan.ops
		source_id:    route.source_id
		target_id:    route.target_id
		frame_bounds: common.Bounds{
			width:  plan.width
			height: plan.height
		}
		grid:         dimension(route.connection.attr('grid'), config.default_connection_grid,
			'connection grid')!
	}
	mut points := orthogonal_route_points(mut route_ctx)
	parallel_bundle := has_parallel_connection_peers(route.connection, route.connections)!
	mut offset := parallel_connection_offset(route.connection, route.connections, route.index)!
	if route.kind == 'traffic'
		&& has_matching_route(route.connections, route.source_id, route.target_id)
		&& !parallel_bundle {
		logger.debug('IUVECRCP0001', 'offsetting duplicate route ${route.source_id} -> ${route.target_id}')
		offset += config.default_traffic_offset
	}
	if offset != 0 {
		points = offset_route_points(points, offset)
	}
	return points
}

fn parallel_connection_offset(
	connection ast.Node,
	connections []ast.Node,
	connection_index int
) !f64 {
	if !parse_bool(connection.attr('parallel'), false, 'parallel')! {
		return 0
	}
	source_id := endpoint_id(connection.attr('src'))
	target_id := endpoint_id(connection.attr('dst'))
	mut parallel_count := 0
	mut parallel_position := -1
	mut current_connection_index := 0
	for candidate in connections {
		if candidate.tag == 'line' {
			continue
		}
		current_connection_index++
		if !parse_bool(candidate.attr('parallel'), false, 'parallel')!
			|| endpoint_id(candidate.attr('src')) != source_id
			|| endpoint_id(candidate.attr('dst')) != target_id {
			continue
		}
		if current_connection_index == connection_index {
			parallel_position = parallel_count
		}
		parallel_count++
	}
	if parallel_count < 2 || parallel_position < 0 {
		return 0
	}
	centered_position := f64(parallel_position) - f64(parallel_count - 1) / 2
	return centered_position * config.default_parallel_connection_offset
}

fn has_parallel_connection_peers(connection ast.Node, connections []ast.Node) !bool {
	if !parse_bool(connection.attr('parallel'), false, 'parallel')! {
		return false
	}
	source_id := endpoint_id(connection.attr('src'))
	target_id := endpoint_id(connection.attr('dst'))
	mut parallel_count := 0
	for candidate in connections {
		if candidate.tag == 'line'
			|| !parse_bool(candidate.attr('parallel'), false, 'parallel')!
			|| endpoint_id(candidate.attr('src')) != source_id
			|| endpoint_id(candidate.attr('dst')) != target_id {
			continue
		}
		parallel_count++
		if parallel_count > 1 {
			return true
		}
	}
	return false
}

fn routed_connection_op(route request.ConnectionContext) !common.DrawOp {
	connection := route.connection
	return common.DrawOp{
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

fn resolve_connection_endpoint(ctx request.ConnectionContext, is_source bool) !common.Point {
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

fn endpoint_id(reference string) string {
	return reference.all_after_last('.')
}
