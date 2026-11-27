// Diagram schematu bazy (SVG) rysowany z katalogu PostgreSQL, wiec pokazuje tez tabele utworzone przez studenta.
const SVG = "http://www.w3.org/2000/svg";
const ROW = 20;
const HEAD = 28;
const PAD = 10;
const GAP_X = 90;
const GAP_Y = 28;
const FONT = "13px ui-monospace, Consolas, monospace";

async function readSchema(db) {
  const columns = await db.query(`
    SELECT table_name, column_name, data_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    ORDER BY table_name, ordinal_position`);
  const keys = await db.query(`
    SELECT c.relname AS t, a.attname AS col
    FROM pg_constraint con
    JOIN pg_class c ON c.oid = con.conrelid
    JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = ANY (con.conkey)
    WHERE con.contype = 'p' AND con.connamespace = 'public'::regnamespace`);
  const refs = await db.query(`
    SELECT c.relname AS src, a.attname AS src_col, cf.relname AS dst, af.attname AS dst_col,
      -- powiazanie jest obowiazkowe, gdy zadna kolumna klucza obcego nie dopuszcza NULL
      NOT EXISTS (SELECT 1 FROM pg_attribute n
                  WHERE n.attrelid = con.conrelid AND n.attnum = ANY (con.conkey) AND NOT n.attnotnull) AS required,
      -- klucz obcy, ktory jest tez kluczem glownym albo UNIQUE, daje powiazanie jeden do jednego
      EXISTS (SELECT 1 FROM pg_constraint u
              WHERE u.conrelid = con.conrelid AND u.contype IN ('p', 'u')
                AND u.conkey @> con.conkey AND u.conkey <@ con.conkey) AS single
    FROM pg_constraint con
    CROSS JOIN LATERAL unnest(con.conkey, con.confkey) AS k(s, d)
    JOIN pg_class c ON c.oid = con.conrelid
    JOIN pg_class cf ON cf.oid = con.confrelid
    JOIN pg_attribute a ON a.attrelid = con.conrelid AND a.attnum = k.s
    JOIN pg_attribute af ON af.attrelid = con.confrelid AND af.attnum = k.d
    WHERE con.contype = 'f' AND con.connamespace = 'public'::regnamespace`);

  const tables = new Map();
  for (const r of columns.rows) {
    if (!tables.has(r.table_name)) tables.set(r.table_name, { name: r.table_name, columns: [] });
    tables.get(r.table_name).columns.push({ name: r.column_name, type: r.data_type, pk: false, fk: false });
  }
  const col = (t, c) => tables.get(t)?.columns.find((x) => x.name === c);
  for (const k of keys.rows) if (col(k.t, k.col)) col(k.t, k.col).pk = true;
  for (const f of refs.rows) if (col(f.src, f.src_col)) col(f.src, f.src_col).fk = true;
  return { tables, refs: refs.rows };
}

// tabela, ktora nie wskazuje innych, stoi w kolumnie 0; tabela z kluczem obcym stoi na prawo od wskazywanej
function levels(tables, refs) {
  const level = new Map();
  const visit = (t, path) => {
    if (level.has(t)) return level.get(t);
    if (path.has(t)) return 0;
    path.add(t);
    const targets = refs.filter((r) => r.src === t && r.dst !== t).map((r) => visit(r.dst, path) + 1);
    path.delete(t);
    const l = Math.max(0, ...targets);
    level.set(t, l);
    return l;
  };
  for (const t of tables.keys()) visit(t, new Set());
  return level;
}

// symbol kurzej stopki (crow's foot) przy koncu linii; dir to kierunek, w ktorym linia odchodzi od tabeli
// one: dokladnie jeden, zero-one: zero albo jeden, zero-many: zero albo wiele
function crowFoot(x, y, dir, kind) {
  const g = el("g", { class: `mark ${kind}` });
  const at = (d) => x + dir * d;
  if (kind === "zero-many") {
    g.append(el("path", { d: `M${x},${y - 7} L${at(12)},${y} L${x},${y + 7}` }));
  } else {
    g.append(el("path", { d: `M${at(8)},${y - 7} V${y + 7}` }));
  }
  if (kind === "one") {
    g.append(el("path", { d: `M${at(13)},${y - 7} V${y + 7}` }));
  } else {
    g.append(el("circle", { cx: at(kind === "zero-many" ? 18 : 17), cy: y, r: 4.5 }));
  }
  return g;
}

function el(name, attrs = {}, text) {
  const e = document.createElementNS(SVG, name);
  for (const [k, v] of Object.entries(attrs)) e.setAttribute(k, v);
  if (text !== undefined) e.textContent = text;
  return e;
}

export async function drawSchema(db) {
  const { tables, refs } = await readSchema(db);
  const box = document.createElement("div");
  box.className = "result schema-view";
  const info = document.createElement("div");
  info.className = "info";
  info.textContent =
    "Schemat bazy. PK oznacza klucz główny, FK klucz obcy. Linia łączy klucz obcy z kluczem głównym " +
    "tabeli wskazywanej. Symbol przy tabeli określa, ile wierszy tej tabeli może odpowiadać jednemu " +
    "wierszowi tabeli po drugiej stronie linii. Dwie kreski oznaczają dokładnie jeden wiersz, kółko " +
    "z kreską zero albo jeden, a rozwidlenie z kółkiem zero, jeden albo wiele. Najechanie kursorem " +
    "na tabelę wyróżnia jej powiązania.";
  box.append(info);
  if (tables.size === 0) {
    info.textContent = "Baza nie zawiera tabel.";
    return box;
  }

  const measure = document.createElement("canvas").getContext("2d");
  measure.font = FONT;
  const textWidth = (s) => measure.measureText(s).width;

  // kolumny diagramu wedlug poziomu, w kolumnie tabele uporzadkowane wedlug polozenia tabel wskazywanych
  const level = levels(tables, refs);
  const byLevel = [];
  for (const [t, l] of level) (byLevel[l] ??= []).push(t);
  const pos = new Map();
  let x = PAD;
  for (const names of byLevel) {
    if (!names) continue;
    const anchor = (t) => {
      const ys = refs.filter((r) => r.src === t && pos.has(r.dst)).map((r) => pos.get(r.dst).y);
      return ys.length ? ys.reduce((a, b) => a + b, 0) / ys.length : Infinity;
    };
    names.sort((a, b) => anchor(a) - anchor(b) || a.localeCompare(b));
    const width = Math.max(...names.map((t) => {
      const tb = tables.get(t);
      return Math.max(textWidth(t) + 20, ...tb.columns.map((c) => textWidth(`${c.name}  ${c.type}`) + 70));
    }));
    let y = PAD;
    for (const t of names) {
      const h = HEAD + tables.get(t).columns.length * ROW + 6;
      pos.set(t, { x, y, w: width, h });
      y += h + GAP_Y;
    }
    x += width + GAP_X;
  }

  const svgW = x - GAP_X + PAD;
  const svgH = Math.max(...[...pos.values()].map((p) => p.y + p.h)) + PAD;
  const svg = el("svg", { width: svgW, height: svgH, viewBox: `0 0 ${svgW} ${svgH}`, class: "schema" });
  const rowY = (t, c) => {
    const p = pos.get(t);
    const i = tables.get(t).columns.findIndex((x) => x.name === c);
    return p.y + HEAD + i * ROW + ROW / 2;
  };

  const edges = el("g");
  for (const r of refs) {
    if (r.src === r.dst || !pos.has(r.src) || !pos.has(r.dst)) continue;
    const s = pos.get(r.src);
    const d = pos.get(r.dst);
    const y1 = rowY(r.src, r.src_col);
    const y2 = rowY(r.dst, r.dst_col);
    // linia wychodzi z boku tabeli zwroconego do tabeli wskazywanej
    const leftward = d.x < s.x;
    const x1 = leftward ? s.x : s.x + s.w;
    const x2 = leftward ? d.x + d.w : d.x;
    const dx = (leftward ? -1 : 1) * Math.max(40, Math.abs(x2 - x1) / 2);
    const g = el("g", { class: "edge", "data-src": r.src, "data-dst": r.dst });
    g.append(el("path", { d: `M${x1},${y1} C${x1 + dx},${y1} ${x2 - dx},${y2} ${x2},${y2}` }));
    const off = leftward ? -1 : 1;
    g.append(crowFoot(x1, y1, off, r.single ? "zero-one" : "zero-many"));
    g.append(crowFoot(x2, y2, -off, r.required ? "one" : "zero-one"));
    edges.append(g);
  }
  svg.append(edges);

  for (const [t, p] of pos) {
    const g = el("g", { class: "table", "data-table": t });
    g.append(el("rect", { x: p.x, y: p.y, width: p.w, height: p.h, rx: 5 }));
    g.append(el("rect", { x: p.x, y: p.y, width: p.w, height: HEAD - 4, rx: 5, class: "head" }));
    g.append(el("text", { x: p.x + 10, y: p.y + 17, class: "name" }, t));
    tables.get(t).columns.forEach((c, i) => {
      const y = p.y + HEAD + i * ROW + 14;
      const keyText = [c.pk && "PK", c.fk && "FK"].filter(Boolean).join(" ");
      g.append(el("text", { x: p.x + 10, y, class: "key" }, keyText));
      g.append(el("text", { x: p.x + 58, y, class: c.pk ? "col pk" : "col" }, c.name));
      g.append(el("text", { x: p.x + p.w - 10, y, "text-anchor": "end", class: "type" }, c.type));
    });
    // wyroznienie powiazan wybranej tabeli
    g.addEventListener("mouseenter", () => {
      svg.classList.add("focus");
      for (const e of edges.children) {
        const on = e.dataset.src === t || e.dataset.dst === t;
        e.classList.toggle("on", on);
        if (on) {
          svg.querySelector(`[data-table="${e.dataset.src}"]`)?.classList.add("on");
          svg.querySelector(`[data-table="${e.dataset.dst}"]`)?.classList.add("on");
        }
      }
      g.classList.add("on");
    });
    g.addEventListener("mouseleave", () => {
      svg.classList.remove("focus");
      svg.querySelectorAll(".on").forEach((e) => e.classList.remove("on"));
    });
    svg.append(g);
  }

  const scroll = document.createElement("div");
  scroll.className = "schema-scroll";
  scroll.append(svg);
  box.append(scroll);
  return box;
}
