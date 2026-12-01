// Glue between the page and the MoonBit wasm module (`app/` package).
// The module does the parsing, layout, camera and all drawing decisions;
// this file only forwards canvas calls, input events and file downloads.
(() => {
  'use strict';

  const FONT = 'system-ui, -apple-system, "Segoe UI", Roboto, "Helvetica Neue", sans-serif';
  const STORAGE_KEY = 'mermaid3d.source';
  // Set by a host that embeds the page (the IntelliJ plugin): the host owns
  // the source text and the file saving, so the editor panel is hidden.
  const EMBEDDED = document.documentElement.hasAttribute('data-embedded');

  const $ = (id) => document.getElementById(id);
  const canvas = $('view');
  const source = $('source');
  const status = $('status');

  const prepare = (context) => {
    context.lineCap = 'round';
    context.lineJoin = 'round';
    context.textBaseline = 'middle';
    return context;
  };

  const screen = prepare(canvas.getContext('2d'));
  const measurer = document.createElement('canvas').getContext('2d');
  let ctx = screen;          // current drawing target
  let exportCanvas = null;   // off-screen target while a PNG is rendered
  let measureSize = 0;
  let lastFont = '';
  let lastAlign = -1;
  let framePending = false;
  let wasm = null;

  const font = (size, weight) => `${weight} ${size}px ${FONT}`;

  const imports = {
    canvas: {
      clear: (w, h) => ctx.clearRect(0, 0, w, h),
      set_fill: (color) => { ctx.fillStyle = color; },
      set_stroke: (color) => { ctx.strokeStyle = color; },
      set_alpha: (alpha) => { ctx.globalAlpha = alpha; },
      set_line_width: (width) => { ctx.lineWidth = width; },
      begin_path: () => ctx.beginPath(),
      move_to: (x, y) => ctx.moveTo(x, y),
      line_to: (x, y) => ctx.lineTo(x, y),
      close_path: () => ctx.closePath(),
      circle: (x, y, radius) => ctx.arc(x, y, radius, 0, 2 * Math.PI),
      fill: () => ctx.fill(),
      stroke: () => ctx.stroke(),
      fill_rect: (x, y, w, h) => ctx.fillRect(x, y, w, h),
      fill_linear: (x0, y0, x1, y1, from, to) => {
        const gradient = ctx.createLinearGradient(x0, y0, x1, y1);
        gradient.addColorStop(0, from);
        gradient.addColorStop(1, to);
        ctx.fillStyle = gradient;
      },
      stroke_linear: (x0, y0, x1, y1, from, to) => {
        const gradient = ctx.createLinearGradient(x0, y0, x1, y1);
        gradient.addColorStop(0, from);
        gradient.addColorStop(1, to);
        ctx.strokeStyle = gradient;
      },
      fill_radial: (x, y, radius, from, to) => {
        const gradient = ctx.createRadialGradient(x, y, 0, x, y, radius);
        gradient.addColorStop(0, from);
        gradient.addColorStop(1, to);
        ctx.fillStyle = gradient;
      },
      set_shadow: (color, blur, dy) => {
        ctx.shadowColor = color;
        ctx.shadowBlur = blur;
        ctx.shadowOffsetX = 0;
        ctx.shadowOffsetY = dy;
      },
      set_font: (size, weight) => {
        const next = font(size, weight);
        if (next !== lastFont) {
          ctx.font = next;
          lastFont = next;
        }
      },
      fill_text: (text, x, y, align) => {
        if (align !== lastAlign) {
          ctx.textAlign = align === 1 ? 'left' : 'center';
          lastAlign = align;
        }
        ctx.fillText(text, x, y);
      },
      set_transform: (a, b, c, d, e, f) => ctx.setTransform(a, b, c, d, e, f),
      reset_transform: () => ctx.setTransform(1, 0, 0, 1, 0, 0),
      measure: (text, size) => {
        if (size !== measureSize) {
          measurer.font = font(size, 500);
          measureSize = size;
        }
        return measurer.measureText(text).width;
      },
    },
    host: {
      begin_export: (w, h) => {
        exportCanvas = document.createElement('canvas');
        exportCanvas.width = w;
        exportCanvas.height = h;
        ctx = prepare(exportCanvas.getContext('2d'));
        lastFont = '';
        lastAlign = -1;
      },
      end_export: (fileName) => {
        const finished = exportCanvas;
        exportCanvas = null;
        ctx = screen;
        lastFont = '';
        lastAlign = -1;
        if (typeof window.mermaid3dSave === 'function') {
          // The host saves the file; it gets the image as a data URL.
          window.mermaid3dSave(fileName, finished.toDataURL('image/png'));
          return;
        }
        finished.toBlob((blob) => {
          if (!blob) {
            showStatus('error', 'The browser could not create the PNG (the image may be too large).');
            return;
          }
          const link = document.createElement('a');
          link.href = URL.createObjectURL(blob);
          link.download = fileName;
          link.click();
          setTimeout(() => URL.revokeObjectURL(link.href), 1000);
        }, 'image/png');
      },
      request_frame: () => {
        if (framePending) return;
        framePending = true;
        requestAnimationFrame((time) => {
          framePending = false;
          wasm.frame(time);
        });
      },
    },
  };

  function showStatus(kind, message) {
    status.textContent = message;
    status.classList.toggle('error', kind === 'error');
  }

  function applySource(fresh) {
    const [kind, ...rest] = wasm.set_source(source.value, fresh ? 1 : 0).split('|');
    showStatus(kind, rest.join('|'));
    if (EMBEDDED) return;
    try { localStorage.setItem(STORAGE_KEY, source.value); } catch { /* storage unavailable */ }
  }

  function resizeCanvas() {
    const ratio = window.devicePixelRatio || 1;
    const w = Math.max(1, Math.round(canvas.clientWidth * ratio));
    const h = Math.max(1, Math.round(canvas.clientHeight * ratio));
    if (canvas.width !== w || canvas.height !== h) {
      canvas.width = w;
      canvas.height = h;
      prepare(screen);
    }
    wasm.resize(w, h, ratio);
  }

  function bindPointer() {
    const ratio = () => window.devicePixelRatio || 1;
    const at = (event) => {
      const box = canvas.getBoundingClientRect();
      return [(event.clientX - box.left) * ratio(), (event.clientY - box.top) * ratio()];
    };
    canvas.addEventListener('pointerdown', (event) => {
      canvas.setPointerCapture(event.pointerId);
      canvas.classList.add('dragging');
      wasm.pointer_down(event.pointerId, ...at(event), event.button, event.shiftKey ? 1 : 0);
    });
    canvas.addEventListener('pointermove', (event) => {
      wasm.pointer_move(event.pointerId, ...at(event));
    });
    const release = (event) => {
      canvas.classList.remove('dragging');
      wasm.pointer_up(event.pointerId);
    };
    canvas.addEventListener('pointerup', release);
    canvas.addEventListener('pointercancel', release);
    canvas.addEventListener('wheel', (event) => {
      event.preventDefault();
      const lines = event.deltaMode === 1 ? 16 : 1;
      wasm.wheel(...at(event), event.deltaY * lines);
    }, { passive: false });
    canvas.addEventListener('contextmenu', (event) => event.preventDefault());
    canvas.addEventListener('dblclick', () => wasm.reset_view());
  }

  function bindControls() {
    const hint = $('hint');
    const setMode = (spatial) => {
      wasm.set_spatial(spatial ? 1 : 0);
      $('depth-field').classList.toggle('is-disabled', !spatial);
      $('rotate-field').classList.toggle('is-disabled', !spatial);
      $('arrange-field').classList.toggle('is-disabled', !spatial);
      hint.textContent = spatial
        ? 'Drag to rotate · Shift-drag or right-drag to pan · Scroll to zoom · Double-click to reset'
        : 'Drag to pan · Scroll to zoom · Double-click to reset';
    };
    document.querySelectorAll('input[name="mode"]').forEach((radio) => {
      radio.addEventListener('change', () => setMode(radio.value === '3d'));
    });
    setMode(true);

    $('arrange').addEventListener('change', (event) => wasm.set_arrangement(Number(event.target.value)));
    $('links').addEventListener('change', (event) => wasm.set_link_style(Number(event.target.value)));
    $('depth').addEventListener('input', (event) => wasm.set_depth(Number(event.target.value)));
    $('rotate').addEventListener('change', (event) => wasm.set_auto_rotate(event.target.checked ? 1 : 0));
    $('reset').addEventListener('click', () => wasm.reset_view());

    const save = (spatial) => {
      const problem = wasm.export_png(spatial, Number($('scale').value), $('transparent').checked ? 1 : 0);
      if (problem) showStatus('error', problem);
    };
    $('save-2d').addEventListener('click', () => save(0));
    $('save-3d').addEventListener('click', () => save(1));

    const root = document.documentElement;
    const setTheme = (dark) => {
      root.dataset.theme = dark ? 'dark' : 'light';
      wasm.set_theme(dark ? 1 : 0);
    };
    setTheme(window.matchMedia('(prefers-color-scheme: dark)').matches);
    $('theme').addEventListener('click', () => setTheme(root.dataset.theme !== 'dark'));

    const samples = globalThis.MERMAID3D_SAMPLES || [];
    const picker = $('sample');
    samples.forEach((sample, index) => picker.add(new Option(sample.name, String(index))));
    picker.addEventListener('change', () => {
      if (picker.value === '') return;
      source.value = samples[Number(picker.value)].source;
      picker.value = '';
      applySource(true);
    });

    let timer = 0;
    source.addEventListener('input', () => {
      clearTimeout(timer);
      timer = setTimeout(() => applySource(false), 150);
    });

    if (EMBEDDED) return;
    let saved = null;
    try { saved = localStorage.getItem(STORAGE_KEY); } catch { /* storage unavailable */ }
    source.value = saved || (samples[0] ? samples[0].source : '');
  }

  async function start() {
    const bytes = Uint8Array.from(atob(globalThis.MERMAID3D_WASM), (c) => c.charCodeAt(0));
    // The module is compiled for wasm-gc and passes strings as JS strings.
    const options = { builtins: ['js-string'], importedStringConstants: '_' };
    const { instance } = await WebAssembly.instantiate(bytes, imports, options);
    wasm = instance.exports;
    bindControls();
    bindPointer();
    new ResizeObserver(resizeCanvas).observe(canvas);
    resizeCanvas();
    if (EMBEDDED) {
      showStatus('ok', 'Open a Mermaid or Markdown file to see its diagram.');
    } else {
      applySource(true);
    }
    // Functions for an embedding host.
    window.mermaid3d = {
      // Show `text`; `fresh` moves the camera to the home position.
      setSource: (text, fresh) => {
        source.value = text;
        applySource(fresh);
      },
      setTheme: (dark) => {
        document.documentElement.dataset.theme = dark ? 'dark' : 'light';
        wasm.set_theme(dark ? 1 : 0);
      },
    };
  }

  start().catch((error) => {
    console.error(error);
    showStatus('error',
      'Could not start the WebAssembly module. This page needs a browser with WebAssembly GC and JS string builtins (Chrome 131+, Firefox 134+, Safari 18.4+). ' + error.message);
  });
})();
