// This Source Code Form is subject to the terms of the Mozilla Public
// License, v. 2.0. If a copy of the MPL was not distributed with this
// file, You can obtain one at https://mozilla.org/MPL/2.0/.

(() => {
    const darkThemes = ['ayu', 'navy', 'coal'];
    const lightThemes = ['light', 'rust'];

    function enhanceMermaidDiagrams() {
        for (const svg of document.querySelectorAll('.mermaid svg')) {
            if (svg.dataset.vawsZoomReady === 'true') {
                continue;
            }
            svg.dataset.vawsZoomReady = 'true';
            const viewport = svg.closest('.mermaid');
            if (!viewport) {
                continue;
            }
            viewport.classList.add('vaws-mermaid-zoom');

            const original = svg.viewBox.baseVal;
            const base = { x: original.x, y: original.y, width: original.width, height: original.height };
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

            const controls = document.createElement('div');
            controls.className = 'vaws-mermaid-controls';
            const addButton = (label, title, action) => {
                const button = document.createElement('button');
                button.type = 'button';
                button.textContent = label;
                button.title = title;
                button.setAttribute('aria-label', title);
                button.addEventListener('click', action);
                controls.appendChild(button);
            };
            addButton('+', 'Zoom in', () => zoomAt(1.25));
            addButton('−', 'Zoom out', () => zoomAt(0.8));
            addButton('Reset', 'Reset diagram zoom', () => {
                zoom = 1;
                view = { ...base };
                applyView();
            });
            viewport.insertBefore(controls, svg);

            svg.style.maxWidth = 'none';
            svg.style.width = '100%';
            svg.style.touchAction = 'none';
            svg.addEventListener('wheel', (event) => {
                event.preventDefault();
                zoomAt(event.deltaY < 0 ? 1.15 : 0.87, event.clientX, event.clientY);
            }, { passive: false });
            svg.addEventListener('pointerdown', (event) => {
                if (event.button !== 0) {
                    return;
                }
                drag = {
                    pointerId: event.pointerId,
                    x: event.clientX,
                    y: event.clientY,
                    view: { ...view },
                };
                svg.setPointerCapture(event.pointerId);
                svg.classList.add('vaws-mermaid-dragging');
            });
            svg.addEventListener('pointermove', (event) => {
                if (!drag || drag.pointerId !== event.pointerId) {
                    return;
                }
                const rect = svg.getBoundingClientRect();
                view = {
                    ...drag.view,
                    x: drag.view.x - ((event.clientX - drag.x) / rect.width) * drag.view.width,
                    y: drag.view.y - ((event.clientY - drag.y) / rect.height) * drag.view.height,
                };
                applyView();
            });
            const stopDragging = () => {
                drag = null;
                svg.classList.remove('vaws-mermaid-dragging');
            };
            svg.addEventListener('pointerup', stopDragging);
            svg.addEventListener('pointercancel', stopDragging);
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
