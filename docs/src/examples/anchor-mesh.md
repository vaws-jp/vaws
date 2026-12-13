# Anchor Mesh: Event-Driven Commerce

This larger sample uses invisible anchors as routing junctions between service
tiers. The gateway-to-service and service-to-data paths use parallel lanes with
distinct connection points. Anchor objects do not appear in the preview; their
connections remain visible.

{{#tabs name="examples-anchor-mesh"}}
{{#tab name="SVG"}}

![Event-driven commerce architecture with invisible anchor junctions](previews/anchor-mesh.svg)

{{#endtab}}
{{#tab name="Code"}}

Source: [samples/anchor-mesh.xml](samples/anchor-mesh.xml).

See [Connections](../spec/connections.md#invisible-anchor-objects) for
`<anchor>` and parallel connection details.

{{#endtab}}
{{#endtabs}}
