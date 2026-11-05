// Kolorowanie skladni SQL w edytorze: tekst dzielony wyrazeniem regularnym na fragmenty (tokeny).
export const KEYWORDS = new Set(`
  select from where and or not in is null like ilike between order by group having limit offset
  distinct as asc desc nulls first last join inner left right full outer cross on using natural union
  intersect except all any exists case when then else end insert into values update set delete
  returning extract year month day create table drop alter add column rename to primary key foreign references constraint
  unique check default index view if cascade restrict begin commit rollback with true false
  integer int bigint smallint serial numeric decimal real text varchar char date timestamp boolean
`.trim().split(/\s+/));

export const FUNCTIONS = new Set(`
  count sum avg min max round ceil floor abs coalesce nullif lower upper length trim
  substring concat now current_date date_part date_trunc to_char cast
`.trim().split(/\s+/));

// kolejnosc ma znaczenie: komentarze i teksty przed slowami, zeby slowo w tekscie nie bylo kolorowane
const TOKEN = /(--[^\n]*|\/\*[\s\S]*?(?:\*\/|$))|('(?:[^']|'')*'?)|("[^"]*"?)|(\b\d+(?:\.\d+)?\b)|([A-Za-z_]\w*)/g;

function escape(s) {
  return s.replace(/&/g, "&amp;").replace(/</g, "&lt;").replace(/>/g, "&gt;");
}

export function highlightSql(text) {
  let html = "";
  let last = 0;
  for (const m of text.matchAll(TOKEN)) {
    html += escape(text.slice(last, m.index));
    const [token, comment, str, , num, word] = m;
    let cls = "";
    if (comment) cls = "com";
    else if (str) cls = "str";
    else if (num) cls = "num";
    else if (word && KEYWORDS.has(word.toLowerCase())) cls = "kw";
    else if (word && FUNCTIONS.has(word.toLowerCase())) cls = "fn";
    html += cls ? `<span class="${cls}">${escape(token)}</span>` : escape(token);
    last = m.index + token.length;
  }
  // pusty ostatni wiersz tez musi miec wysokosc, inaczej warstwy rozjezdzaja sie przy przewijaniu
  return html + escape(text.slice(last)) + "\n";
}
