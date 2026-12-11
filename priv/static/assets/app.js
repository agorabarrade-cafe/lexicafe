(() => {
  if (!window.Phoenix || !window.LiveView) {
    console.error("No se pudieron cargar los recursos necesarios para conectar la partida.");
    return;
  }
  const token = document.querySelector('meta[name="csrf-token"]').getAttribute('content');
  const hooks = {
    TileDrag: {
      mounted() {
        this.listeners = new AbortController();
        const options = {signal: this.listeners.signal};

        this.el.addEventListener('pointerdown', event => this.startDrag(event), options);
        this.el.addEventListener('pointermove', event => this.moveDrag(event), options);
        this.el.addEventListener('pointerup', event => this.endDrag(event), options);

        for (const name of ['pointercancel', 'lostpointercapture']) {
          this.el.addEventListener(name, event => {
            if (event.pointerId === this.drag?.pointerId) this.resetDrag();
          }, options);
        }

        window.addEventListener('pointerdown', () => { this.dragClick = null; }, {
          ...options, capture: true
        });
        this.el.addEventListener('click', event => {
          const dragClick = this.dragClick;
          if (!dragClick || !event.detail || performance.now() > dragClick.expires) return;
          if (event.pointerType && (event.pointerType !== 'touch' ||
              event.pointerId !== dragClick.pointerId)) return;

          this.dragClick = null;
          event.preventDefault();
          event.stopImmediatePropagation();
        }, {...options, capture: true});

        window.addEventListener('blur', () => this.resetDrag(), options);
        window.screen.orientation?.addEventListener('change', () => this.resetDrag(), options);
      },

      updated() {
        const drag = this.drag;
        if (drag && (drag.version !== this.el.dataset.dragVersion ||
            !this.el.contains(drag.button) ||
            drag.button.dataset.dragSource !== drag.source ||
            drag.button.dataset.rackIndex !== drag.rackIndex)) {
          this.cancelDrag();
        }
      },

      disconnected() { this.cancelDrag(); },

      destroyed() {
        this.resetDrag();
        this.listeners.abort();
      },

      startDrag(event) {
        if (this.drag || event.pointerType !== 'touch' || !event.isPrimary) return;
        const version = this.el.dataset.dragVersion;
        const button = event.target.closest('[data-drag-source]');
        if (!button || !version) return;

        this.drag = {
          pointerId: event.pointerId,
          button,
          version,
          source: button.dataset.dragSource,
          rackIndex: button.dataset.rackIndex,
          origin: button.getAttribute('phx-value-pos'),
          startX: event.clientX,
          startY: event.clientY
        };
        button.setPointerCapture(event.pointerId);
      },

      moveDrag(event) {
        const drag = this.drag;
        if (event.pointerId !== drag?.pointerId || drag.cancelled) return;
        drag.x = event.clientX;
        drag.y = event.clientY;

        if (!drag.tile) {
          if (Math.hypot(drag.x - drag.startX, drag.y - drag.startY) < 8) return;
          const tile = document.createElement('div');
          const target = document.createElement('div');
          tile.className = 'drag-tile';
          target.className = 'drag-target';
          target.hidden = true;
          tile.setAttribute('aria-hidden', 'true');
          target.setAttribute('aria-hidden', 'true');
          const letter = drag.button.querySelector('b') || drag.button.querySelector('span');
          tile.append(letter.textContent.trim(),
            drag.button.querySelector('small').cloneNode(true));
          document.body.append(tile, target);
          drag.tile = tile;
          drag.target = target;
          this.drawDrag(drag);
        }
      },

      dropCell(x, y) {
        const cell = document.elementFromPoint(x, y)?.closest('[data-drop-cell]');
        return cell && this.el.contains(cell) ? cell : null;
      },

      drawDrag(drag) {
        const edge = 52;
        const height = document.documentElement.clientHeight;
        if (drag.y >= 0 && drag.y < height) {
          const speed = Math.max(0, edge - drag.y) - Math.max(0, drag.y - height + edge);
          if (speed) window.scrollBy({top: -Math.round(speed / 4), behavior: 'instant'});
        }

        drag.tile.style.transform = `translate(${drag.x}px, ${drag.y}px) translate(-50%, -135%)`;
        const rect = this.dropCell(drag.x, drag.y)?.getBoundingClientRect();
        drag.target.hidden = !rect;
        if (rect) {
          Object.assign(drag.target.style, {
            transform: `translate(${rect.left}px, ${rect.top}px)`,
            width: `${rect.width}px`,
            height: `${rect.height}px`
          });
        }
        drag.frame = requestAnimationFrame(() => this.drawDrag(drag));
      },

      endDrag(event) {
        const drag = this.drag;
        if (event.pointerId !== drag?.pointerId) return;

        if (drag.tile || drag.cancelled) {
          this.dragClick = {pointerId: drag.pointerId, expires: performance.now() + 700};
          const cell = !drag.cancelled && this.dropCell(event.clientX, event.clientY);
          if (cell) {
            this.pushEvent('drop_tile', {
              source: drag.source,
              rack_index: drag.rackIndex,
              origin: drag.origin,
              destination: cell.dataset.dropCell,
              version: drag.version
            }, () => {});
          }
        }
        this.resetDrag();
      },

      cancelDrag() {
        const drag = this.drag;
        if (!drag) return;
        this.removeDragVisuals(drag);
        // Keep tracking this pointer through release so the cancelled gesture cannot click.
        drag.cancelled = true;
      },

      removeDragVisuals(drag) {
        cancelAnimationFrame(drag.frame);
        drag.tile?.remove();
        drag.target?.remove();
      },

      resetDrag() {
        const drag = this.drag;
        if (!drag) return;
        this.drag = null;
        this.removeDragVisuals(drag);
        if (drag.button.hasPointerCapture(drag.pointerId)) {
          drag.button.releasePointerCapture(drag.pointerId);
        }
      }
    },
    SurrenderDialog: {
      mounted() {
        this.onCancel = (event) => {
          event.preventDefault();
          this.el.querySelector('#surrender-cancel').click();
        };
        this.el.addEventListener('cancel', this.onCancel);
        this.el.showModal();
      },

      destroyed() {
        this.el.removeEventListener('cancel', this.onCancel);
        this.el.close();
        requestAnimationFrame(() => {
          if (!document.getElementById('surrender-dialog')) {
            const target = document.getElementById('surrender-action')
              || document.getElementById('game-result');
            target?.focus();
          }
        });
      }
    },
    CopyInvite: {
      mounted() {
        this.onCopy = async () => {
          try {
            await navigator.clipboard.writeText(location.href);
            const label = this.el.querySelector('.share-action');
            if (label) label.textContent = '✓ COPIADO';
          } catch (_) {
            prompt('Copia el enlace de la partida:', location.href);
          }
        };
        this.el.addEventListener('click', this.onCopy);
      },
      destroyed() { this.el.removeEventListener('click', this.onCopy); }
    }
  };
  const socket = new window.LiveView.LiveSocket('/live', window.Phoenix.Socket, {
    params: {_csrf_token: token}, hooks
  });
  socket.connect();
  window.liveSocket = socket;
})();
