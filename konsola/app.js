import { PGlite, types } from "./pglite/index.js";
import { drawSchema } from "./schemat.js";
import { highlightSql } from "./podswietlanie.js";
import { attachHints } from "./podpowiedzi.js";

const sqlBox = document.getElementById("sql");
const highlight = document.getElementById("highlight");
const results = document.getElementById("results");
const statusLine = document.getElementById("status");
const runButton = document.getElementById("run");
const resetButton = document.getElementById("reset");
const diagramButton = document.getElementById("diagram");

// baza jest zapisywana w przegladarce (IndexedDB), wiec zmiany zostaja po odswiezeniu strony
// daty i czas pokazujemy w zapisie PostgreSQL, bez zamiany na obiekt Date (ten gubil godzine i strefe)
const asText = (v) => v;
const db = new PGlite("idb://sklep-sql", {
  parsers: { [types.DATE]: asText, [types.TIMESTAMP]: asText, [types.TIMESTAMPTZ]: asText },
});

async function loadInitialData() {
  const script = await fetch("../cwiczenia/baza/sklep.sql").then((r) => r.text());
  await db.exec(script);
}

async function start() {
  // strefa czasowa przegladarki, tak jak w serwerze zainstalowanym na komputerze studenta
  // nieznana nazwa strefy (np. Etc/Unknown) nie moze zatrzymac startu, zostaje wtedy UTC
  await db.exec(`SET TimeZone = '${Intl.DateTimeFormat().resolvedOptions().timeZone}'`).catch(() => {});
  const check = await db.query("SELECT to_regclass('public.products') AS t");
  if (check.rows[0].t === null) {
    statusLine.textContent = "Wczytywanie danych sklepu...";
    await loadInitialData();
  }
  sqlBox.value = localStorage.getItem("editor") ?? "SELECT * FROM products;";
  paint();
  runButton.disabled = false;
  diagramButton.disabled = false;
  resetButton.disabled = false;
  await showSchema();
  statusLine.textContent = "Baza gotowa";
}

// nazwy tabel i kolumn do podpowiedzi w edytorze
let knownTables = new Map();
attachHints(sqlBox, () => knownTables);

async function showSchema() {
  const res = await db.query(`
    SELECT table_name, column_name, data_type
    FROM information_schema.columns
    WHERE table_schema = 'public'
    ORDER BY table_name, ordinal_position`);
  const tables = Map.groupBy(res.rows, (r) => r.table_name);
  knownTables = new Map([...tables].map(([name, columns]) => [name, columns.map((c) => c.column_name)]));
  const box = document.getElementById("schema");
  box.replaceChildren();
  for (const [name, columns] of tables) {
    const details = document.createElement("details");
    const summary = document.createElement("summary");
    summary.textContent = name;
    const list = document.createElement("ul");
    for (const c of columns) {
      const item = document.createElement("li");
      item.textContent = c.column_name + " ";
      const type = document.createElement("span");
      type.className = "type";
      type.textContent = c.data_type;
      item.append(type);
      list.append(item);
    }
    details.append(summary, list);
    box.append(details);
  }
}

function paint() {
  highlight.innerHTML = highlightSql(sqlBox.value);
  highlight.scrollTop = sqlBox.scrollTop;
  highlight.scrollLeft = sqlBox.scrollLeft;
}

function selectedSql() {
  const { selectionStart: a, selectionEnd: b, value } = sqlBox;
  return a !== b ? value.slice(a, b) : value;
}

function cellText(value) {
  if (typeof value === "object") {
    return JSON.stringify(value);
  }
  return String(value);
}

function withoutComments(sql) {
  return sql.replace(/--[^\n]*/g, "").replace(/\/\*[\s\S]*?\*\//g, "");
}

function renderResult(r, sql) {
  const box = document.createElement("div");
  box.className = "result";
  const info = document.createElement("div");
  info.className = "info";
  box.append(info);

  if (r.fields.length === 0) {
    // przy INSERT/UPDATE/DELETE liczba zmienionych wierszy (takze 0) mowi, czy warunek cos objal
    const dml = /^(INSERT|UPDATE|DELETE)\b/i.test(withoutComments(sql).trim());
    info.textContent = dml
      ? `Polecenie wykonane, liczba zmienionych wierszy: ${r.affectedRows ?? 0}`
      : "Polecenie wykonane";
    return box;
  }

  info.textContent = `Liczba wierszy: ${r.rows.length}`;
  const table = document.createElement("table");
  const head = table.createTHead().insertRow();
  for (const f of r.fields) {
    const th = document.createElement("th");
    th.textContent = f.name;
    head.append(th);
  }
  const body = table.createTBody();
  // wiersze jako tablice, bo kolumny wyniku moga miec te same nazwy, np. count(*), count(city)
  for (const row of r.rows) {
    const tr = body.insertRow();
    for (const v of row) {
      const td = tr.insertCell();
      if (v === null) {
        td.textContent = "NULL";
        td.className = "null";
      } else {
        td.textContent = cellText(v);
        if (typeof v === "number") td.className = "num";
      }
    }
  }
  box.append(table);
  return box;
}

// dzieli tekst na polecenia po sredniku, pomijajac sredniki w tekstach '...', nazwach "..." i komentarzach
// shortcut: bez obslugi $$...$$, E'...' i zagniezdzonych /* */, wystarcza do SELECT, DML i DDL z cwiczen
function splitStatements(text) {
  const parts = [];
  let start = 0;
  let i = 0;
  while (i < text.length) {
    const c = text[i];
    if (c === "'" || c === '"') {
      i = text.indexOf(c, i + 1);
      if (i === -1) break;
    } else if (c === "-" && text[i + 1] === "-") {
      i = text.indexOf("\n", i);
      if (i === -1) break;
    } else if (c === "/" && text[i + 1] === "*") {
      i = text.indexOf("*/", i + 2);
      if (i === -1) break;
      i++;
    } else if (c === ";") {
      parts.push(text.slice(start, i + 1));
      start = i + 1;
    }
    i++;
  }
  parts.push(text.slice(start));
  // fragment z samymi komentarzami (np. znacznik bez rozwiazania) albo sam srednik nie jest poleceniem
  return parts.map((p) => p.trim()).filter((p) => withoutComments(p).replace(/;/g, "").trim());
}

function statementLabel(sql) {
  const box = document.createElement("pre");
  box.className = "stmt";
  box.textContent = sql;
  return box;
}

// kazde polecenie osobno: blad w jednym nie ukrywa wynikow pozostalych
async function run() {
  const sql = selectedSql().trim();
  if (!sql) return;
  const statements = splitStatements(sql);
  const out = [];
  for (const stmt of statements) {
    let boxes;
    try {
      boxes = (await db.exec(stmt, { rowMode: "array" })).map((r) => renderResult(r, stmt));
    } catch (e) {
      const box = document.createElement("div");
      box.className = "result error";
      box.textContent = "Błąd: " + e.message;
      boxes = [box];
    }
    if (statements.length > 1) boxes[0].prepend(statementLabel(stmt));
    out.push(...boxes);
  }
  results.replaceChildren(...out);
  // w przerwanej transakcji odczyt schematu tez konczy sie bledem, panel zostaje wtedy bez zmian
  await showSchema().catch(() => {});
}

function save() {
  const blob = new Blob([sqlBox.value], { type: "text/plain" });
  const link = document.createElement("a");
  link.href = URL.createObjectURL(blob);
  link.download = "rozwiazania.sql";
  link.click();
  URL.revokeObjectURL(link.href);
}

// pierwsze klikniecie tylko pyta, drugie przywraca baze (bez okna dialogowego)
let resetArmed = false;
let resetTimer;
async function reset() {
  if (!resetArmed) {
    resetArmed = true;
    resetButton.textContent = "Kliknij ponownie, aby usunąć zmiany";
    resetButton.classList.add("confirm");
    resetTimer = setTimeout(() => {
      resetArmed = false;
      resetButton.textContent = "Przywróć bazę początkową";
      resetButton.classList.remove("confirm");
    }, 4000);
    return;
  }
  clearTimeout(resetTimer);
  resetArmed = false;
  resetButton.textContent = "Przywróć bazę początkową";
  resetButton.classList.remove("confirm");
  // ROLLBACK konczy transakcje, ktora student mogl zostawic otwarta
  await db.exec("ROLLBACK; DROP SCHEMA public CASCADE; CREATE SCHEMA public;");
  await loadInitialData();
  results.replaceChildren();
  await showSchema();
  statusLine.textContent = "Przywrócono bazę początkową";
}

runButton.addEventListener("click", run);
diagramButton.addEventListener("click", async () => {
  try {
    results.replaceChildren(await drawSchema(db));
  } catch (e) {
    // np. w przerwanej transakcji katalog tez jest niedostepny
    const box = document.createElement("div");
    box.className = "result error";
    box.textContent = "Błąd: " + e.message;
    results.replaceChildren(box);
  }
});
resetButton.addEventListener("click", reset);
document.getElementById("save").addEventListener("click", save);
document.getElementById("load").addEventListener("change", async (e) => {
  const file = e.target.files[0];
  if (file) sqlBox.value = await file.text();
  paint();
  localStorage.setItem("editor", sqlBox.value);
});
sqlBox.addEventListener("input", () => {
  localStorage.setItem("editor", sqlBox.value);
  paint();
});
sqlBox.addEventListener("scroll", () => {
  highlight.scrollTop = sqlBox.scrollTop;
  highlight.scrollLeft = sqlBox.scrollLeft;
});
sqlBox.addEventListener("keydown", (e) => {
  if (e.key === "Enter" && e.ctrlKey) {
    e.preventDefault();
    run();
  }
});

start().catch((e) => {
  statusLine.textContent = "Nie udało się uruchomić bazy: " + e.message;
});
