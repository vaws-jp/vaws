module engine

import internal.config
import internal.entity.request
import internal.entity.model.ast
import internal.entity.model.common

fn layout_connections(frame ast.Node, settings config.Settings, mut plan common.Plan) ! {
	logger := config.load().logger()
	mut context := request.ConnectionContext{
		theme:          plan.theme
		settings:       settings
		centers:        map[string]common.Point{}
		bounds:         map[string]common.Bounds{}
		ports:          map[string]bool{}
		endpoint_ids:   map[string]string{}
		anchor_counts:  map[string]int{}
		anchor_objects: map[string]bool{}
	}
	index_plan_endpoints(plan, mut context)
	index_anchor_objects(frame, mut context)!
	mut connections := []ast.Node{}
	collect_layered_connections(frame, 'default', mut connections)
	context.connections = connections
	reserved_anchor_points := reserve_explicit_anchor_points(connections, context)!
	mut used_anchor_points := map[string][]int{}
	mut connection_index := 0
	for connection in connections {
		first_op := plan.ops.len
		if connection.tag == 'line' {
			logger.debug('IUVECLC0001', connection.attr('id'))
			append_direct_line(connection, context.settings, mut plan)!
		} else {
			connection_index++
			logger.debug('IUVECLC0002', '${connection.attr('src')} -> ${connection.attr('dst')}')
			context.connection = connection
			context.index = connection_index
			append_routed_connection(mut context, reserved_anchor_points,
				mut used_anchor_points, mut plan)!
		}
		display := analyze_display(connection)!
		for index in first_op .. plan.ops.len {
			plan.ops[index].layer_id = connection.attr('__layer_id')
			plan.ops[index].visible = display.visible
			plan.ops[index].opacity = display.opacity
			plan.ops[index].z_index = display.z_index
		}
	}
	if parse_bool(frame.attr('debug'), false, 'debug')! {
		append_anchor_debug_operations(context, used_anchor_points, mut plan)!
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
		context.endpoint_ids[op.id] = op.id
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
			context.anchor_counts[op.id] = context.settings.default_connection_anchor_points_per_side
			if op.endpoint_alias != '' {
				context.centers[op.endpoint_alias] = center
				context.bounds[op.endpoint_alias] = context.bounds[op.id]
				context.endpoint_ids[op.endpoint_alias] = op.id
				context.anchor_counts[op.endpoint_alias] = context.settings.default_connection_anchor_points_per_side
			}
		} else if op.kind == 'port' {
			context.centers[op.id] = common.Point{
				x: op.x + op.width / 2
				y: op.y + op.height / 2
			}
			context.ports[op.id] = true
			context.anchor_counts[op.id] = 1
		}
	}
}

fn index_anchor_objects(node ast.Node, mut context request.ConnectionContext) ! {
	if node.tag == 'anchor' {
		id := node.attr('id')
		x := signed_dimension(node.attr('x'), 'anchor x', context.settings)!
		y := signed_dimension(node.attr('y'), 'anchor y', context.settings)!
		width := dimension(node.attr('width'), 0, 'anchor width', context.settings)!
		height := dimension(node.attr('height'), 0, 'anchor height', context.settings)!
		points_per_side := dimension_int(node.attr('points-per-side'),
			context.settings.default_connection_anchor_points_per_side, 'anchor points-per-side')!
		context.centers[id] = common.Point{
			x: x + width / 2
			y: y + height / 2
		}
		context.bounds[id] = common.Bounds{
			x:      x
			y:      y
			width:  width
			height: height
		}
		context.endpoint_ids[id] = id
		context.anchor_counts[id] = points_per_side
		context.anchor_objects[id] = true
		return
	}
	for child in node.children {
		if child.tag != 'frame' {
			index_anchor_objects(child, mut context)!
		}
	}
}

fn append_anchor_debug_operations(
	context request.ConnectionContext,
	used_anchor_points map[string][]int,
	mut plan common.Plan
) ! {
	mut endpoint_ids := []string{}
	for id, owner in context.endpoint_ids {
		if id == owner {
			endpoint_ids << id
		}
	}
	endpoint_ids.sort()
	for id in endpoint_ids {
		points_per_side := context.anchor_counts[id] or {
			context.settings.default_connection_anchor_points_per_side
		}
		used := used_anchor_points[id] or { []int{} }
		if id in context.ports {
			point := context.centers[id] or { continue }
			append_anchor_debug_point(mut plan, id, point, 0 in used)
			continue
		}
		box := context.bounds[id] or { continue }
		if id in context.anchor_objects {
			plan.ops << common.DrawOp{
				kind:         'anchor_debug_box'
				label:        '${id} (${points_per_side}/side)'
				x:            box.x
				y:            box.y
				width:        box.width
				height:       box.height
				fill:         'none'
				stroke:       '#7C3AED'
				style:        'dashed'
				stroke_width: 1.5
				font_size:    11
			}
		}
		for index in 0 .. points_per_side * 4 {
			point := connection_anchor_point(box, index, points_per_side, context.settings)!
			append_anchor_debug_point(mut plan, '${id} ${connection_anchor_reference(index, points_per_side)}', point, index in used)
		}
	}
}

fn append_anchor_debug_point(mut plan common.Plan, label string, point common.Point, used bool) {
	plan.ops << common.DrawOp{
		kind:         'anchor_debug_point'
		label:        label
		x:            point.x
		y:            point.y
		radius:       if used { 4 } else { 2.5 }
		fill:         if used { '#F97316' } else { '#FFFFFF' }
		stroke:       if used { '#C2410C' } else { '#7C3AED' }
		style:        if used { 'used' } else { 'free' }
		stroke_width: 1
	}
}

fn append_direct_line(connection ast.Node, settings config.Settings, mut plan common.Plan) ! {
	logger := config.load().logger()
	x1 := dimension(connection.attr('x1'), dimension(connection.attr('x'), 0, 'line x',
		settings)!, 'line x1', settings)!
	y1 := dimension(connection.attr('y1'), dimension(connection.attr('y'), 0, 'line y',
		settings)!, 'line y1', settings)!
	x2 := dimension(connection.attr('x2'), 0, 'line x2', settings)!
	y2 := dimension(connection.attr('y2'), 0, 'line y2', settings)!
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
		stroke_width: dimension(connection.attr('stroke-width'), settings.default_line_stroke_width,
			'line stroke width', settings)!
	}
}

fn append_routed_connection(
	mut context request.ConnectionContext,
	reserved_anchor_points map[string][]int,
	mut used_anchor_points map[string][]int,
	mut plan common.Plan
) ! {
	connection := context.connection
	source_reference_id := endpoint_id(connection.attr('src'))
	target_reference_id := endpoint_id(connection.attr('dst'))
	context.source_id = context.endpoint_ids[source_reference_id] or { source_reference_id }
	context.target_id = context.endpoint_ids[target_reference_id] or { target_reference_id }
	if context.source_id !in context.centers {
		return error('connection source `${context.source_id}` was not found')
	}
	if context.target_id !in context.centers {
		return error('connection destination `${context.target_id}` was not found')
	}
	context.kind = validated_connection_kind(connection)!
	context.stroke_style = connection_stroke_style(connection)!
	parallel_count := connection_parallel_count(connection)!
	source_anchors := connection_endpoint_anchors(context, true, parallel_count,
		reserved_anchor_points,
		mut used_anchor_points)!
	target_anchors := connection_endpoint_anchors(context, false, parallel_count,
		reserved_anchor_points,
		mut used_anchor_points)!
	for parallel_index in 0 .. parallel_count {
		mut parallel_context := context
		parallel_context.connection = connection_with_anchors(connection,
			source_anchors[parallel_index], target_anchors[parallel_index])
		parallel_context.source = resolve_connection_endpoint(parallel_context, true)!
		parallel_context.target = resolve_connection_endpoint(parallel_context, false)!
		parallel_context.points = routed_connection_points(parallel_context, plan,
			parallel_index)!
		plan.ops << routed_connection_op(parallel_context, parallel_index, parallel_count)!
	}
}

fn connection_parallel_count(connection ast.Node) !int {
	return analyze_parallel_count(connection.attr('parallel'))
}

fn connection_endpoint_anchors(
	context request.ConnectionContext,
	is_source bool,
	count int,
	reserved_anchor_points map[string][]int,
	mut used_anchor_points map[string][]int
) ![]string {
	id := if is_source { context.source_id } else { context.target_id }
	point_owner := context.endpoint_ids[id] or { id }
	other_id := if is_source { context.target_id } else { context.source_id }
	if id in context.ports {
		used := used_anchor_points[point_owner] or { []int{} }
		if count > 1 || used.len > 0 {
			return error('connection endpoint `${id}` is a port with only one available connection point')
		}
		used_anchor_points[point_owner] = [0]
		return ['']
	}
	box := context.bounds[id] or { return error('connection endpoint `${id}` has no bounds') }
	other := context.centers[other_id] or {
		return error('connection endpoint `${other_id}` was not found')
	}
	side_attr := if is_source { 'src-side' } else { 'dst-side' }
	anchor_attr := if is_source { 'src-anchor' } else { 'dst-anchor' }
	side_text := context.connection.attr(side_attr)
	anchor_text := context.connection.attr(anchor_attr)
	points_per_side := context.anchor_counts[id] or {
		context.settings.default_connection_anchor_points_per_side
	}
	side := resolve_connection_side(box, side_text, anchor_text, other)!
	position := connection_anchor_position_for_count(anchor_text, points_per_side,
		context.settings)!
	fixed_side := (side_text != '' && side_text != 'auto') || anchor_text.contains('-')
	pin_preferred := anchor_text != ''
	anchor_slot := if anchor_text.contains('-') {
		anchor_text
	} else if anchor_text != '' {
		'${side}-${anchor_text}'
	} else {
		'${side}-center'
	}
	return allocate_connection_anchor_points(point_owner, box, points_per_side, side, position,
		anchor_slot, fixed_side, pin_preferred, count,
		reserved_anchor_points[point_owner] or { []int{} }, context.settings,
		mut used_anchor_points)
}

fn reserve_explicit_anchor_points(
	connections []ast.Node,
	context request.ConnectionContext
) !map[string][]int {
	mut reserved := map[string][]int{}
	mut connection_index := 0
	for connection in connections {
		if connection.tag == 'line' {
			continue
		}
		connection_index++
		mut current := context
		current.connection = connection
		current.index = connection_index
		source_reference_id := endpoint_id(connection.attr('src'))
		target_reference_id := endpoint_id(connection.attr('dst'))
		current.source_id = current.endpoint_ids[source_reference_id] or {
			source_reference_id
		}
		current.target_id = current.endpoint_ids[target_reference_id] or {
			target_reference_id
		}
		for is_source in [true, false] {
			id := if is_source { current.source_id } else { current.target_id }
			if id in current.ports {
				continue
			}
			anchor_attr := if is_source { 'src-anchor' } else { 'dst-anchor' }
			anchor_text := connection.attr(anchor_attr)
			if anchor_text == '' {
				continue
			}
			other_id := if is_source { current.target_id } else { current.source_id }
			box := current.bounds[id] or {
				return error('connection endpoint `${id}` has no bounds')
			}
			other := current.centers[other_id] or {
				return error('connection endpoint `${other_id}` was not found')
			}
			side_attr := if is_source { 'src-side' } else { 'dst-side' }
			side := resolve_connection_side(box, connection.attr(side_attr), anchor_text, other)!
			points_per_side := current.anchor_counts[id] or { current.settings.default_connection_anchor_points_per_side }
			position := connection_anchor_position_for_count(anchor_text, points_per_side,
				current.settings)!
			anchor_index := connection_anchor_index(side, position, points_per_side,
				current.settings)
			point_owner := current.endpoint_ids[id] or { id }
			mut endpoint_points := reserved[point_owner] or { []int{} }
			if anchor_index in endpoint_points {
				return error('connection endpoint `${id}` anchor `${anchor_text}` is assigned to multiple connections')
			}
			endpoint_points << anchor_index
			reserved[point_owner] = endpoint_points
		}
	}
	return reserved
}

fn connection_with_anchors(connection ast.Node, source_anchor string, target_anchor string) ast.Node {
	mut attrs := connection.attrs.clone()
	if source_anchor != '' {
		attrs['src-anchor'] = source_anchor
		attrs.delete('src-side')
	}
	if target_anchor != '' {
		attrs['dst-anchor'] = target_anchor
		attrs.delete('dst-side')
	}
	mut parallel_connection := connection
	parallel_connection.attrs = attrs
	return parallel_connection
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

fn routed_connection_points(
	route request.ConnectionContext,
	plan common.Plan,
	parallel_index int
) ![]common.Point {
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
		grid:         dimension(route.connection.attr('grid'), route.settings.default_connection_grid,
			'connection grid', route.settings)!
		settings:     route.settings
	}
	mut points := orthogonal_route_points(mut route_ctx)
	offset := parallel_route_offset(route, parallel_index)!
	if offset != 0 {
		points = offset_route_points(points, offset)
	}
	return points
}

fn parallel_route_offset(route request.ConnectionContext, parallel_index int) !f64 {
	source_id := route.source_id
	target_id := route.target_id
	mut parallel_count := 0
	mut parallel_start := 0
	mut current_connection_index := 0
	for candidate in route.connections {
		if candidate.tag == 'line' {
			continue
		}
		current_connection_index++
		candidate_source_id := route.endpoint_ids[endpoint_id(candidate.attr('src'))] or {
			endpoint_id(candidate.attr('src'))
		}
		candidate_target_id := route.endpoint_ids[endpoint_id(candidate.attr('dst'))] or {
			endpoint_id(candidate.attr('dst'))
		}
		if candidate_source_id != source_id || candidate_target_id != target_id {
			continue
		}
		candidate_count := connection_parallel_count(candidate)!
		if current_connection_index < route.index {
			parallel_start += candidate_count
		}
		parallel_count += candidate_count
	}
	if parallel_count < 2 {
		return 0
	}
	position := parallel_start + parallel_index
	centered_position := f64(position) - f64(parallel_count - 1) / 2
	return centered_position * route.settings.default_parallel_connection_offset
}

fn routed_connection_op(
	route request.ConnectionContext,
	parallel_index int,
	parallel_count int
) !common.DrawOp {
	connection := route.connection
	base_label := if connection.attr('label') != '' {
		connection.attr('label')
	} else {
		connection_label(route.index)
	}
	label := if parallel_count > 1 { '${base_label}-${parallel_index + 1}' } else { base_label }
	id := if connection.attr('id') != '' && parallel_index > 0 {
		'${connection.attr('id')}-parallel-${parallel_index + 1}'
	} else {
		connection.attr('id')
	}
	return common.DrawOp{
		kind:         'line'
		id:           id
		label:        label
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
			route.settings.default_connection_stroke_width, 'connection width', route.settings)!,
			'connection stroke width', route.settings)!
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
	points_per_side := ctx.anchor_counts[id] or { ctx.settings.default_connection_anchor_points_per_side }
	return connection_point(box, ctx.connection.attr(side_attr), ctx.connection.attr(anchor_attr),
		other, points_per_side, ctx.settings)
}

fn connection_label(index int) string {
	return if index < 10 { 'L0${index}' } else { 'L${index}' }
}

fn endpoint_id(reference string) string {
	return reference.all_after_last('.')
}
