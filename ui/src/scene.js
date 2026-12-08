/* Mesh coordinates are millimetres. WalletPose uses the same exported part bases in game. */
export const Scene = (() => {
  let scene,
    renderer,
    camera,
    host,
    model,
    meta,
    meshes = [],
    overlays = [],
    session = 0,
    paintSeq = 0,
    state = 0,
    az = -1.24,
    el = 0.62,
    zoom = 1,
    target,
    radius,
    down,
    observer,
    input,
    notify,
    mode = {},
    coverCanvas,
    coverMap;
  const V = (...v) => new THREE.Vector3(...v);
  const anchor = () => new THREE.Vector2();
  const ray = () => new THREE.Raycaster();
  function matrix(b) {
    return new THREE.Matrix4().set(
      b[3],
      b[6],
      b[9],
      b[0] * 1000,
      b[4],
      b[7],
      b[10],
      b[1] * 1000,
      b[5],
      b[8],
      b[11],
      b[2] * 1000,
      0,
      0,
      0,
      1,
    );
  }
  function redraw() {
    if (!renderer || !radius || !host.clientWidth) return;
    const w = host.clientWidth,
      h = host.clientHeight;
    renderer.setSize(w, h, false);
    camera.aspect = w / h;
    camera.position
      .copy(target)
      .add(
        V(
          Math.cos(az) * Math.cos(el),
          Math.sin(az) * Math.cos(el),
          Math.sin(el),
        ).multiplyScalar((radius * zoom) / Math.min(1, w / h)),
      );
    camera.lookAt(target);
    camera.updateProjectionMatrix();
    renderer.render(scene, camera);
    mode.changed?.();
  }
  let progress = 0,
    foldFrame = 0,
    fitting = null,
    fittingId,
    fittingSeq = 0;
  function clearFitting() {
    ++fittingSeq;
    fittingId = undefined;
    if (!fitting) return;
    fitting.removeFromParent();
    fitting.traverse((o) => {
      if (o.isMesh) {
        o.geometry.dispose();
        o.material.map?.dispose();
        o.material.dispose();
      }
    });
    fitting = null;
  }
  async function fittingChange() {
    const id = model?.charm;
    if (id === fittingId) return;
    clearFitting();
    if (!id || !mode.fittingBase || !mode.socket || !/^\w+$/.test(id)) return;
    fittingId = id;
    const seq = fittingSeq;
    try {
      const resp = await fetch(mode.fittingBase + id + ".json");
      if (!resp.ok) throw Error();
      const rows = await resp.json();
      if (seq !== fittingSeq) return;
      fitting = new THREE.Group();
      scene.add(fitting);
      for (const b of rows) {
        const g = new THREE.BufferGeometry();
        for (const [k, a, n, s] of [
          ["position", b.p, 3, 0.01],
          ["normal", b.n, 3, 1 / 127],
          ["uv", b.uv, 2, 0.0001],
        ])
          g.setAttribute(
            k,
            new THREE.Float32BufferAttribute(
              a.map((v) => v * s),
              n,
            ),
          );
        g.setIndex(b.i);
        const tex = new THREE.TextureLoader().load(
          mode.fittingBase + b.tex + ".png",
          () => {
            if (seq === fittingSeq) redraw();
          },
        );
        tex.flipY = false;
        tex.colorSpace = THREE.SRGBColorSpace;
        fitting.add(
          new THREE.Mesh(
            g,
            new THREE.MeshStandardMaterial({
              map: tex,
              side: THREE.DoubleSide,
            }),
          ),
        );
      }
      pose();
    } catch {
      if (seq === fittingSeq) notify("Accessory preview unavailable");
    }
  }
  function pose() {
    const box = new THREE.Box3();
    for (const m of meshes) {
      const { part, roll } = m.userData;
      const at = (k) =>
        matrix(roll != null ? meta.rolls[part][k][roll] : meta.poses[part][k]);
      if (progress === 0 || progress === 1) m.matrix.copy(at(progress));
      else {
        const ends = (m.userData.ends ??= [0, 1].map((k) => {
            const p = V(),
              q = new THREE.Quaternion(),
              s = V();
            at(k).decompose(p, q, s);
            return { p, q, s };
          })),
          [a, b] = ends;
        m.matrix.compose(
          V().lerpVectors(a.p, b.p, progress),
          new THREE.Quaternion().slerpQuaternions(a.q, b.q, progress),
          V().lerpVectors(a.s, b.s, progress),
        );
      }
      m.matrixWorldNeedsUpdate = true;
      m.visible =
        !meta.samples[part] || meta.samples[part] === (progress < 0.5 ? 1 : 34);
      if (m.visible) {
        if (!m.geometry.boundingBox) m.geometry.computeBoundingBox();
        box.union(m.geometry.boundingBox.clone().applyMatrix4(m.matrix));
      }
    }
    if (fitting) {
      const panel = meshes.find((m) => m.userData.part === mode.socket[0]);
      if (panel) {
        fitting.position.copy(
          V(...mode.socket.slice(1)).applyMatrix4(panel.matrix),
        );
        box.union(new THREE.Box3().setFromObject(fitting));
      }
    }
    target = box.getCenter(V());
    let extent = box.getBoundingSphere(new THREE.Sphere()).radius;
    radius = extent * 2.95;
    mode.size?.((2 * radius * Math.tan(Math.PI / 10)) / 1000);
    redraw();
  }
  function disposeOver() {
    for (const m of overlays) {
      m.parent.remove(m);
      m.geometry.dispose();
      m.material.map.dispose();
      m.material.dispose();
    }
    overlays = [];
  }
  async function layers() {
    const seq = ++paintSeq;
    disposeOver();
    const entries = model?.layers || [];
    for (let i = 0; i < entries.length; i++) {
      const b = entries[i],
        m = meshes.find((o) => o.userData.part === b.part);
      if (!m) continue;
      const tile = await PressInk.tile(b);
      if (seq !== paintSeq) return;
      const tex = new THREE.CanvasTexture(tile);
      tex.colorSpace = THREE.SRGBColorSpace;
      const p = [],
        uv = [],
        inds = [],
        w = Math.sqrt(b.grid.length / 3),
        d = w - 1;
      for (let j = 0; j < w * w; j++) {
        p.push(...b.grid.slice(3 * j, 3 * j + 3).map((n) => n / 10));
        uv.push((j % w) / d, 1 - Math.floor(j / w) / d);
      }
      const add = (...t) => {
        if (t.every((j) => b.grid[3 * j] !== 9999)) inds.push(...t);
      };
      for (let y = 0; y < d; y++)
        for (let x = 0; x < d; x++) {
          const j = w * y + x;
          add(j, j + w, j + 1);
          add(j + 1, j + w, j + w + 1);
        }
      const g = new THREE.BufferGeometry();
      g.setAttribute("position", new THREE.Float32BufferAttribute(p, 3));
      g.setAttribute("uv", new THREE.Float32BufferAttribute(uv, 2));
      g.setIndex(inds);
      const o = new THREE.Mesh(
        g,
        new THREE.MeshBasicMaterial({
          map: tex,
          transparent: true,
          depthWrite: false,
          polygonOffset: true,
          polygonOffsetFactor: -2,
          side: THREE.DoubleSide,
        }),
      );
      o.userData.layer = i;
      o.userData.mask = b.grid
        .filter((_, i) => i % 3 === 0)
        .map((x) => (x !== 9999 ? 1 : 0))
        .join("");
      o.renderOrder = 1 + i;
      m.add(o);
      overlays.push(o);
    }
    redraw();
  }
  function close() {
    cancelAnimationFrame(foldFrame);
    progress = 0;
    clearFitting();
    coverMap?.dispose();
    coverMap = coverCanvas = null;
    session++;
    paintSeq++;
    observer?.disconnect();
    observer = null;
    disposeOver();
    for (const m of meshes) {
      m.geometry.dispose();
      m.material.dispose();
    }
    meshes = [];
    renderer?.dispose();
    renderer?.forceContextLoss();
    renderer = null;
    if (host) {
      host.replaceChildren();
      host.onpointerdown =
        host.onpointermove =
        host.onpointerup =
        host.onwheel =
        host.oncontextmenu =
          null;
    }
    down = null;
    meta = model = radius = null;
  }
  async function open(div, kind, finish, get, onNotice, opts = {}) {
    close();
    mode = opts;
    const epoch = session;
    host = div;
    model = finish;
    input = get;
    notify = onNotice;
    const resp = await fetch(
      new URL("../meshes/" + kind + ".mesh", PressInk.url),
    );
    if (!resp.ok) throw Error("Could not load the model");
    const buf = await resp.arrayBuffer();
    if (epoch !== session) return;
    const v = new DataView(buf),
      len = v.getUint32(0, true);
    meta = JSON.parse(new TextDecoder().decode(new Uint8Array(buf, 4, len)));
    scene = new THREE.Scene();
    camera = new THREE.PerspectiveCamera(36, 1, 0.2, 3500);
    camera.up.set(0, 0, 1);
    renderer = new THREE.WebGLRenderer({ antialias: true, alpha: true });
    renderer.setPixelRatio(Math.min(1.75, devicePixelRatio));
    host.append(renderer.domElement);
    scene.add(new THREE.HemisphereLight(0xfff5df, 0xc6c7d6, 1.8));
    for (const [x, y, z, i] of [
      [80, -130, 160, 2.6],
      [-130, 70, 90, 1.5],
    ]) {
      const l = new THREE.DirectionalLight(0xfff3e5, i);
      l.position.set(x, y, z);
      scene.add(l);
    }
    for (const [part, tag, offset, n, k] of meta.geos) {
      let a = 4 + len + offset;
      const pos = new Float32Array(n * 3),
        norm = new Float32Array(n * 3),
        ids = new Uint16Array(k);
      for (let i = 0; i < pos.length; i++, a += 2)
        pos[i] = v.getInt16(a, true) / 10;
      for (let i = 0; i < norm.length; i++, a++) norm[i] = v.getInt8(a) / 127;
      for (let i = 0; i < k; i++, a += 2) ids[i] = v.getUint16(a, true);
      const g = new THREE.BufferGeometry();
      g.setAttribute("position", new THREE.BufferAttribute(pos, 3));
      g.setAttribute("normal", new THREE.BufferAttribute(norm, 3));
      g.setIndex(new THREE.BufferAttribute(ids, 1));
      if (meta.uv) {
        const uv = new Float32Array(2 * n);
        for (let j = 0; j < uv.length; j++, a += 2)
          uv[j] = v.getUint16(a, true) / 65535;
        g.setAttribute("uv", new THREE.BufferAttribute(uv, 2));
      }
      const colors = {
        "01": model.outer,
        "09": model.outer,
        "02": model.inner,
        "03": "79573f",
        "04": "565360",
        "05": "c99d61",
        "06": "e6d0a1",
      };
      const mat = new THREE.MeshStandardMaterial({
        color: "#" + (colors[tag] || "504c50"),
        roughness: tag === "05" ? 0.33 : 0.64,
        metalness: tag === "05" ? 0.56 : 0.08,
        side: THREE.DoubleSide,
      });
      if (tag === "09" && meta.uv && model._style) {
        if (!coverMap) {
          coverCanvas = document.createElement("canvas");
          coverCanvas.width = coverCanvas.height = 512;
          coverMap = new THREE.CanvasTexture(coverCanvas);
          coverMap.flipY = false;
          coverMap.colorSpace = THREE.SRGBColorSpace;
          coverCanvas._painted = () => {
            if (coverMap) {
              coverMap.needsUpdate = true;
              redraw();
            }
          };
          AtelierArt.draw(coverCanvas, model, model._style);
        }
        mat.map = coverMap;
        mat.color.set(0xffffff);
      }
      for (let j = 0; j < (meta.rolls[part] ? 7 : 1); j++) {
        const m = new THREE.Mesh(g, mat);
        m.matrixAutoUpdate = false;
        m.userData = { part, tag, roll: meta.rolls[part] ? j : null };
        scene.add(m);
        meshes.push(m);
      }
    }
    state = 0;
    zoom = 1;
    az = -1.24;
    el = kind === "lune" ? 0.26 : 1.0;
    pose();
    if (mode.cover) faceCover();
    observer = new ResizeObserver(redraw);
    observer.observe(host);
    await layers();
    fittingChange();
    if (epoch !== session) return;
  }
  function faceCover() {
    const m = meshes.find((m) => m.userData.tag === "09");
    if (!m) return;
    const g = m.geometry,
      p = g.attributes.position,
      n = g.attributes.normal;
    let best = -1,
      dir;
    for (let j = 0; j < g.index.count; j += 3) {
      const k = g.index.getX(j),
        b = g.index.getX(j + 1),
        c = g.index.getX(j + 2);
      const area = V()
        .fromBufferAttribute(p, b)
        .sub(V().fromBufferAttribute(p, k))
        .cross(V().fromBufferAttribute(p, c).sub(V().fromBufferAttribute(p, k)))
        .length();
      if (area > best) {
        best = area;
        dir = V().fromBufferAttribute(n, k).transformDirection(m.matrix);
      }
    }
    if (dir) {
      az = Math.atan2(dir.y, dir.x);
      el = Math.asin(Math.max(-0.999, min1(dir.z)));
      redraw();
    }
  }
  function min1(v) {
    return Math.min(0.999, v);
  }
  function refresh() {
    if (model) {
      for (const m of meshes) {
        const tag = m.userData.tag;
        if (tag === "01" || tag === "02")
          m.material.color.set(
            "#" + (tag === "02" ? model.inner : model.outer),
          );
      }
      fittingChange();
    }
    if (model && coverCanvas) AtelierArt.draw(coverCanvas, model, model._style);
    redraw();
  }

  // Interaction coordinates are local to the recipient panel, never to the screen.
  function screen(p) {
    const v = p.clone().project(camera),
      r = host.getBoundingClientRect();
    return {
      x: r.left + ((1 + v.x) * r.width) / 2,
      y: r.top + ((1 - v.y) * r.height) / 2,
    };
  }
  function hit(x, y) {
    if (!renderer) return null;
    const rect = host.getBoundingClientRect(),
      r = ray();
    r.setFromCamera(
      anchor().set(
        ((x - rect.left) / rect.width) * 2 - 1,
        1 - ((y - rect.top) / rect.height) * 2,
      ),
      camera,
    );
    const h = r.intersectObjects(
      meshes.filter((m) => m.visible),
      false,
    )[0];
    if (!h) return null;
    const art = r
      .intersectObjects(
        overlays.filter((o) => o.parent.visible),
        false,
      )
      .find((a) => a.distance <= h.distance + 2);
    const m = h.object,
      part = m.userData.part;
    if (meta.samples[part] || meta.rolls[part]) return null;
    const n = h.face.normal.clone(),
      world = n.clone().transformDirection(m.matrixWorld);
    if (world.dot(r.ray.direction) > 0) n.negate();
    const axis = V(1, 0, 0)
      .applyQuaternion(camera.quaternion)
      .transformDirection(m.matrixWorld.clone().invert());
    axis.addScaledVector(n, -axis.dot(n)).normalize();
    return {
      part,
      sticker: art?.object.userData.layer,
      pose: {
        c: m.worldToLocal(h.point.clone()).toArray(),
        n: n.toArray(),
        x: axis.toArray(),
      },
    };
  }
  function stamp(b, i) {
    const panels = meshes.filter(
        (o) => o.visible && o.userData.part === b.part,
      ),
      m = panels[0];
    if (!m) return false;
    const c = V(...b.pose.c),
      n = V(...b.pose.n),
      x = V(...b.pose.x).applyAxisAngle(n, (-b.angle * Math.PI) / 180),
      y = x.clone().cross(n),
      g = [],
      r = ray(),
      nw = n.clone().transformDirection(m.matrixWorld);
    let valid = 0;
    for (let k = 0; k < 36; k++) {
      const p = c
        .clone()
        .addScaledVector(x, ((k % 6) / 5 - 0.5) * b.size)
        .addScaledVector(y, (Math.floor(k / 6) / 5 - 0.5) * b.size);
      r.set(m.localToWorld(p).addScaledVector(nw, 5), nw.clone().negate());
      r.far = 10;
      const h = r.intersectObjects(panels, false)[0];
      if (!h) {
        g.push(9999, 0, 0);
        continue;
      }
      valid++;
      g.push(
        ...m
          .worldToLocal(h.point.clone().addScaledVector(nw, 0.55 + i * 0.08))
          .toArray()
          .map((v) => Math.round(v * 10)),
      );
    }
    if (valid < 27) return false;
    b.grid = g;
    return true;
  }
  function frame(b) {
    if (!renderer || !b?.pose) return null;
    const m = meshes.find((o) => o.userData.part === b.part);
    if (!m || !m.visible) return null;
    const c = V(...b.pose.c),
      n = V(...b.pose.n),
      p = m.localToWorld(c.clone()),
      nw = n.clone().transformDirection(m.matrixWorld);
    if (nw.dot(camera.position.clone().sub(p)) <= 0) return null;
    const center = screen(p),
      front = hit(center.x, center.y);
    if (front?.part !== b.part || V(...front.pose.c).distanceTo(c) > 3)
      return null;
    const x = V(...b.pose.x).applyAxisAngle(n, (-b.angle * Math.PI) / 180),
      y = x.clone().cross(n),
      corners = [
        [-1, -1],
        [1, -1],
        [1, 1],
        [-1, 1],
      ].map(([u, v]) =>
        screen(
          m.localToWorld(
            c
              .clone()
              .addScaledVector(x, (u * b.size) / 2)
              .addScaledVector(y, (v * b.size) / 2),
          ),
        ),
      );
    return { center, corners };
  }
  function repaint(i) {
    const b = model.layers[i],
      o = overlays.find((o) => o.userData.layer === i);
    if (!o || o.parent.userData.part !== b.part) {
      layers();
      return;
    }
    const a = o.geometry.attributes.position,
      g = b.grid,
      ix = [];
    for (let k = 0; k < 36; k++)
      a.setXYZ(k, g[k * 3] / 10, g[k * 3 + 1] / 10, g[k * 3 + 2] / 10);
    a.needsUpdate = true;
    for (let k = 0; k < 29; k++)
      if (k % 6 !== 5)
        for (const t of [
          [k, k + 6, k + 1],
          [k + 1, k + 6, k + 7],
        ])
          if (t.every((j) => g[j * 3] !== 9999)) ix.push(...t);
    o.geometry.setIndex(ix);
    o.geometry.computeBoundingSphere();
    redraw();
  }
  function orbit(dx, dy) {
    az -= dx * 0.009;
    el = Math.max(-1.53, Math.min(1.53, el + dy * 0.009));
    redraw();
  }
  function scale(d) {
    zoom = Math.max(0.58, Math.min(1.8, zoom * Math.exp(d * 0.001)));
    redraw();
  }
  function home() {
    az = -Math.PI / 2 + 0.08;
    el = 1.23;
    zoom = 0.85;
    redraw();
  }
  return {
    open,
    close,
    layers,
    hit,
    stamp,
    frame,
    repaint,
    orbit,
    scale,
    home,
    refresh,
    faceCover,
    flip() {
      if (meta && renderer) {
        state = 1 - state;
        cancelAnimationFrame(foldFrame);
        const start = performance.now(),
          from = progress,
          to = state,
          ms = 580 * Math.abs(to - from);
        if (ms > 0 && !matchMedia("(prefers-reduced-motion: reduce)").matches) {
          const step = (now) => {
            const t = Math.min(1, (now - start) / ms);
            progress = from + (to - from) * t * t * (3 - 2 * t);
            pose();
            if (t < 1) foldFrame = requestAnimationFrame(step);
          };
          foldFrame = requestAnimationFrame(step);
          return;
        }
        progress = to;
        pose();
      }
    },
  };
})();
