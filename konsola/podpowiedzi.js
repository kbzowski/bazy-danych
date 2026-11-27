// Podpowiadanie nazw w edytorze: tabele i kolumny z bazy, slowa kluczowe i funkcje SQL.
// Lista pojawia sie po wpisaniu dwoch liter (albo po Ctrl+Spacja), Tab wstawia wybrana nazwe.
// Enter wstawia nazwe dopiero po wybraniu jej strzalka, inaczej konczy wiersz jak zwykle.
// Bez listy Tab wstawia wciecie, a Shift+Tab przenosi kursor do poprzedniego elementu strony.
import { KEYWORDS, FUNCTIONS } from "./podswietlanie.js";

const LIMIT = 8;
// po tych slowach podpowiadamy tylko nazwy tabel
const TABLE_CONTEXT = /\b(from|join|into|update|table)\s+\w*$/i;

// getTables zwraca Map, w ktorej kluczem jest nazwa tabeli, a wartoscia lista nazw jej kolumn
export function attachHints(box, getTables) {
  const list = document.createElement("ul");
  list.id = "hints";
  list.setAttribute("role", "listbox");
  list.hidden = true;
  box.after(list);

  let items = [];
  let active = 0;
  let start = 0;
  let navigated = false;

  function candidates(before, word) {
    const tables = getTables();
    const lower = word.toLowerCase();
    const qualified = /([A-Za-z_]\w*)\.\w*$/.exec(before);
    let names;
    if (qualified) {
      // po "tabela." tylko kolumny tej tabeli
      names = tables.get(qualified[1].toLowerCase()) ?? [];
    } else if (TABLE_CONTEXT.test(before)) {
      names = [...tables.keys()];
    } else {
      // najpierw kolumny tabel uzytych w poleceniu, potem pozostale nazwy z bazy, na koncu slowa SQL
      const used = [...tables.keys()].filter((t) => new RegExp(`\\b${t}\\b`, "i").test(box.value));
      names = [
        ...used.flatMap((t) => tables.get(t)),
        ...tables.keys(),
        ...[...tables.values()].flat(),
        ...[...KEYWORDS].map((k) => k.toUpperCase()),
        ...FUNCTIONS,
      ];
    }
    return [...new Set(names)]
      .filter((n) => n.toLowerCase().startsWith(lower) && n.toLowerCase() !== lower)
      .slice(0, LIMIT);
  }

  // shortcut: znak tabulacji liczony jako jeden znak, wystarcza przy zwyklym pisaniu zapytan
  function caretPosition() {
    const style = getComputedStyle(box);
    const before = box.value.slice(0, start);
    const lines = before.split("\n");
    const measure = document.createElement("canvas").getContext("2d");
    measure.font = `${style.fontSize} ${style.fontFamily}`;
    const charWidth = measure.measureText("M").width;
    const lineHeight = parseFloat(style.lineHeight);
    return {
      left: box.offsetLeft + box.clientLeft + parseFloat(style.paddingLeft)
        + lines.at(-1).length * charWidth - box.scrollLeft,
      top: box.offsetTop + box.clientTop + parseFloat(style.paddingTop)
        + lines.length * lineHeight - box.scrollTop,
    };
  }

  function knownWord(word, before) {
    const w = word.toLowerCase();
    const tables = getTables();
    if (TABLE_CONTEXT.test(before)) return tables.has(w);
    return KEYWORDS.has(w) || FUNCTIONS.has(w) || tables.has(w) || [...tables.values()].some((c) => c.includes(w));
  }

  function hide() {
    list.hidden = true;
    items = [];
  }

  function render() {
    list.replaceChildren(...items.map((name, i) => {
      const li = document.createElement("li");
      li.setAttribute("role", "option");
      li.setAttribute("aria-selected", i === active);
      li.textContent = name;
      // mousedown zamiast click, zeby pole edycji nie stracilo kursora
      li.addEventListener("mousedown", (e) => {
        e.preventDefault();
        accept(i);
      });
      return li;
    }));
    const { left, top } = caretPosition();
    list.style.left = `${left}px`;
    list.style.top = `${top}px`;
    list.hidden = false;
  }

  function update(manual = false) {
    const caret = box.selectionStart;
    if (caret !== box.selectionEnd) return hide();
    const before = box.value.slice(0, caret);
    const line = before.slice(before.lastIndexOf("\n") + 1);
    // w komentarzu i w tekscie w apostrofach nie podpowiadamy
    if (line.includes("--") || (before.match(/'/g)?.length ?? 0) % 2 === 1) return hide();
    const word = /\w*$/.exec(before)[0];
    if (!manual && word.length < 2) return hide();
    // po calym slowie (np. DESC, name) lista nie otwiera sie sama, wiec strzalki przesuwaja kursor
    if (!manual && knownWord(word, before)) return hide();
    start = caret - word.length;
    items = candidates(before, word);
    active = 0;
    navigated = false;
    if (items.length === 0) return hide();
    render();
  }

  // execCommand zachowuje mozliwosc cofniecia (Ctrl+Z), setRangeText nie
  function insert(text) {
    if (!document.execCommand("insertText", false, text)) {
      box.setRangeText(text, box.selectionStart, box.selectionEnd, "end");
      box.dispatchEvent(new Event("input"));
    }
  }

  function accept(i) {
    const name = items[i];
    box.setSelectionRange(start, box.selectionStart);
    insert(name);
    hide();
  }

  box.addEventListener("input", (e) => {
    if (e.inputType?.startsWith("insert") || e.inputType?.startsWith("delete")) update();
  });
  box.addEventListener("keydown", (e) => {
    if (e.key === " " && e.ctrlKey) {
      e.preventDefault();
      update(true);
      return;
    }
    if (list.hidden) {
      if (e.key === "Tab" && !e.shiftKey && !e.ctrlKey && !e.altKey) {
        e.preventDefault();
        // przy zaznaczonym tekscie Tab nic nie robi, zeby nie zastapic zaznaczenia spacjami
        if (box.selectionStart === box.selectionEnd) insert("    ");
      }
      return;
    }
    if (e.key === "Enter" && e.ctrlKey) return hide();
    if (e.key === "ArrowDown" || e.key === "ArrowUp") {
      e.preventDefault();
      active = (active + (e.key === "ArrowDown" ? 1 : items.length - 1)) % items.length;
      navigated = true;
      render();
    } else if (e.key === "Tab" || (e.key === "Enter" && navigated)) {
      e.preventDefault();
      accept(active);
    } else if (e.key === "Escape") {
      hide();
    }
  });
  box.addEventListener("blur", hide);
  box.addEventListener("scroll", hide);
  box.addEventListener("click", hide);
  return hide;
}
