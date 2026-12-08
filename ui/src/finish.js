// Recover a tangent frame from a previously saved 6×6 grid. Inventory metadata
// does not need a migration or an additional field to edit older stickers.
export function recover(b) {
  if (b.pose || !Array.isArray(b.grid)) return;
  const cells = Array.from({ length: 36 }, (_, i) =>
    b.grid[i * 3] === 9999
      ? null
      : new THREE.Vector3(...b.grid.slice(i * 3, i * 3 + 3)).multiplyScalar(
          0.1,
        ),
  );
  for (let j = 0; j < 29; j++) {
    if (j % 6 === 5 || !cells[j] || !cells[j + 1] || !cells[j + 6]) continue;
    const dx = cells[j + 1].clone().sub(cells[j]),
      dy = cells[j + 6].clone().sub(cells[j]);
    const n = dy.clone().cross(dx).normalize();
    if (!n.lengthSq()) continue;
    const c = cells[j]
      .clone()
      .addScaledVector(dx, 2.5 - (j % 6))
      .addScaledVector(dy, 2.5 - Math.floor(j / 6));
    b.pose = {
      c: c.addScaledVector(n, -0.6).toArray(),
      n: n.toArray(),
      x: dx
        .normalize()
        .applyAxisAngle(n, (b.angle * Math.PI) / 180)
        .toArray(),
    };
    return;
  }
}
export const packed = (f) => ({
  ...f,
  layers: f.layers.map(({ pose, ...data }) => data),
  _style: undefined,
  _socket: undefined,
});
