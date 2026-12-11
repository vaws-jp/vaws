# UML Diagrams

These examples use the supported core UML strict V1 tags. Each source is
validated and rendered through the same pipeline used by the CLI.

## Class diagram

Classes, interfaces, enumerations, typed compartments, realization, and
multiplicity-bearing associations.

![Class diagram](../images/uml-class.svg)

```xml
{{#include samples/uml-class.xml}}
```

## Component diagram

Components, artifacts, provided interfaces, associations, dependencies, and
automatic interface/fan-out-based component heights. Diagram-level
`component-width` and `component-height` provide defaults; per-component
`width` and `height` override them. The Order Workflow component also shows
`interface-width`, which gives every interface name in that component one
shared width while descriptions use the remaining space.

![Component diagram](../images/uml-component.svg)

```xml
{{#include samples/uml-component.xml}}
```

## Activity diagram

ATM withdrawal swimlanes with supported activity partitions, decisions,
guards, loop routes, and the vaws activity theme.

![Activity diagram](../images/uml-activity.svg)

```xml
{{#include samples/uml-activity.xml}}
```

## Activity diagram - horizontal swimlanes

The same ATM withdrawal flow arranged as horizontal swimlanes for wide process
views.

![Horizontal activity diagram](../images/uml-activity-horizontal.svg)

```xml
{{#include samples/uml-activity-horizontal.xml}}
```

## State-machine diagram

States, initial/final pseudostates, transitions, guards, and state
compartments.

![State-machine diagram](../images/uml-state-machine.svg)

```xml
{{#include samples/uml-state-machine.xml}}
```

## Sequence diagram

Participants/lifelines and ordered call, self, create, return, and destroy
messages.

![Sequence diagram](../images/uml-sequence.svg)

```xml
{{#include samples/uml-sequence.xml}}
```
