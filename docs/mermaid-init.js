// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

(() => {
    const darkThemes = ['ayu', 'navy', 'coal'];
    const lightThemes = ['light', 'rust'];
    const zoomControllers = new WeakMap();
    let activeDrag = null;

    function findDiagramSvg(target) {
        const element = target instanceof Element ? target : target?.parentElement;
        return element?.closest('svg') || null;
    }

    document.addEventListener('click', (event) => {
        const element = event.target instanceof Element ? event.target : event.target?.parentElement;
        const button = element?.closest('[data-vaws-zoom-action]');
        if (!button) {
            return;
        }
        const svg = button.closest('.mermaid')?.querySelector('svg');
        const controller = svg && zoomControllers.get(svg);
        if (!controller) {
            return;
        }
        event.preventDefault();
        if (button.dataset.vawsZoomAction === 'in') {
            controller.zoomAt(1.25);
        } else if (button.dataset.vawsZoomAction === 'out') {
            controller.zoomAt(0.8);
        } else {
            controller.reset();
        }
    });

    document.addEventListener('wheel', (event) => {
        const svg = findDiagramSvg(event.target);
        const controller = svg && zoomControllers.get(svg);
        if (!controller) {
            return;
        }
        event.preventDefault();
        controller.zoomAt(event.deltaY < 0 ? 1.15 : 0.87, event.clientX, event.clientY);
    }, { passive: false });

    document.addEventListener('pointerdown', (event) => {
        const svg = findDiagramSvg(event.target);
        const controller = svg && zoomControllers.get(svg);
        if (!controller || event.button !== 0) {
            return;
        }
        activeDrag = { svg, pointerId: event.pointerId };
        controller.startDrag(event);
        try {
            svg.setPointerCapture(event.pointerId);
        } catch {
            // Synthetic events and some embedded browsers cannot capture a pointer.
        }
    });

    document.addEventListener('pointermove', (event) => {
        if (!activeDrag || activeDrag.pointerId !== event.pointerId) {
            return;
        }
        zoomControllers.get(activeDrag.svg)?.dragTo(event);
    });

    function stopDragging(event) {
        if (!activeDrag || activeDrag.pointerId !== event.pointerId) {
            return;
        }
        zoomControllers.get(activeDrag.svg)?.stopDrag();
        activeDrag = null;
    }

    document.addEventListener('pointerup', stopDragging);
    document.addEventListener('pointercancel', stopDragging);

    function enhanceMermaidDiagrams() {
        for (const svg of document.querySelectorAll('.mermaid svg')) {
            if (zoomControllers.has(svg)) {
                continue;
            }
            const viewport = svg.closest('.mermaid');
            if (!viewport) {
                continue;
            }
            viewport.classList.add('vaws-mermaid-zoom');

            const values = (svg.getAttribute('viewBox') || '').trim().split(/[ ,]+/).map(Number);
            if (values.length !== 4 || !values[2] || !values[3]) {
                continue;
            }
            const base = { x: values[0], y: values[1], width: values[2], height: values[3] };
            let view = { ...base };
            let zoom = 1;
            let drag = null;

            const applyView = () => {
                svg.setAttribute('viewBox', `${view.x} ${view.y} ${view.width} ${view.height}`);
            };
            const zoomAt = (factor, clientX, clientY) => {
                const nextZoom = Math.min(8, Math.max(1, zoom * factor));
                const ratio = nextZoom / zoom;
                if (ratio === 1) {
                    return;
                }
                const rect = svg.getBoundingClientRect();
                if (!rect.width || !rect.height) {
                    return;
                }
                const anchorX = clientX === undefined
                    ? view.x + view.width / 2
                    : view.x + ((clientX - rect.left) / rect.width) * view.width;
                const anchorY = clientY === undefined
                    ? view.y + view.height / 2
                    : view.y + ((clientY - rect.top) / rect.height) * view.height;
                const width = base.width / nextZoom;
                const height = base.height / nextZoom;
                view = {
                    x: anchorX - ((anchorX - view.x) / ratio),
                    y: anchorY - ((anchorY - view.y) / ratio),
                    width,
                    height,
                };
                zoom = nextZoom;
                applyView();
            };
            const reset = () => {
                zoom = 1;
                view = { ...base };
                applyView();
            };
            const startDrag = (event) => {
                drag = {
                    pointerId: event.pointerId,
                    x: event.clientX,
                    y: event.clientY,
                    view: { ...view },
                };
                svg.classList.add('vaws-mermaid-dragging');
            };
            const dragTo = (event) => {
                if (!drag || drag.pointerId !== event.pointerId) {
                    return;
                }
                const rect = svg.getBoundingClientRect();
                if (!rect.width || !rect.height) {
                    return;
                }
                view = {
                    ...drag.view,
                    x: drag.view.x - ((event.clientX - drag.x) / rect.width) * drag.view.width,
                    y: drag.view.y - ((event.clientY - drag.y) / rect.height) * drag.view.height,
                };
                applyView();
            };
            const stopDrag = () => {
                drag = null;
                svg.classList.remove('vaws-mermaid-dragging');
            };
            zoomControllers.set(svg, { zoomAt, reset, startDrag, dragTo, stopDrag });

            if (!viewport.querySelector('.vaws-mermaid-controls')) {
                const controls = document.createElement('div');
                controls.className = 'vaws-mermaid-controls';
                for (const [label, title, action] of [
                    ['+', 'Zoom in', 'in'],
                    ['−', 'Zoom out', 'out'],
                    ['Reset', 'Reset diagram zoom', 'reset'],
                ]) {
                    const button = document.createElement('button');
                    button.type = 'button';
                    button.textContent = label;
                    button.title = title;
                    button.dataset.vawsZoomAction = action;
                    button.setAttribute('aria-label', title);
                    controls.appendChild(button);
                }
                svg.parentNode.insertBefore(controls, svg);
            }

            svg.style.maxWidth = 'none';
            svg.style.width = '100%';
            svg.style.touchAction = 'none';
        }
    }

    function observeMermaidDiagrams() {
        const observer = new MutationObserver(enhanceMermaidDiagrams);
        observer.observe(document.body, { childList: true, subtree: true });
        enhanceMermaidDiagrams();
    }

    const classList = document.getElementsByTagName('html')[0].classList;

    let lastThemeWasLight = true;
    for (const cssClass of classList) {
        if (darkThemes.includes(cssClass)) {
            lastThemeWasLight = false;
            break;
        }
    }

    const theme = lastThemeWasLight ? 'default' : 'dark';
    mermaid.initialize({ startOnLoad: true, theme });
    if (document.readyState === 'loading') {
        document.addEventListener('DOMContentLoaded', observeMermaidDiagrams, { once: true });
    } else {
        observeMermaidDiagrams();
    }

    // Simplest way to make mermaid re-render the diagrams in the new theme is via refreshing the page

    for (const darkTheme of darkThemes) {
        document.getElementById('mdbook-theme-' + darkTheme).addEventListener('click', () => {
            if (lastThemeWasLight) {
                window.location.reload();
            }
        });
    }

    for (const lightTheme of lightThemes) {
        document.getElementById('mdbook-theme-' + lightTheme).addEventListener('click', () => {
            if (!lastThemeWasLight) {
                window.location.reload();
            }
        });
    }
})();
