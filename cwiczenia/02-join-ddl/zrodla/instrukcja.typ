#import "szablon.typ": *
#set document(title: "Złączenia tabel, tworzenie tabel i modyfikacja danych", author: "Bazy danych")
#show: cwiczenie.with(tytul: "Złączenia tabel, tworzenie tabel i modyfikacja danych")

#let er(..a) = dnode(shape: fletcher.shapes.rect, ..a)

// tabela w diagramie schematu: nazwa i lista kolumn
#let tabela-er(nazwa, kolumny) = block(width: 3.6cm)[
  #text(weight: "bold", size: 9pt)[#nazwa]
  #v(-5pt)
  #line(length: 100%, stroke: 0.5pt + accent)
  #v(-5pt)
  #set align(left)
  #text(font: mono, size: 7.5pt, kolumny.join(linebreak()))
]

// wezel diagramu zlaczenia: naglowek i wiersze
#let wezel(naglowek, wiersze) = [#text(font: mono, weight: "bold", size: 9pt, naglowek) \ #text(font: mono, size: 8pt, wiersze.join(linebreak()))]

#www[Instrukcja jest kontynuacją ćwiczenia 1][Spotkanie 2 jest kontynuacją spotkania 1] i korzysta z tej samej bazy sklepu internetowego Mydło
i Powidło sp. z o.o. Obejmuje zapytania, które łączą wiersze kilku tabel, podzapytania, tworzenie
tabel z ograniczeniami oraz dodawanie, zmianę i usuwanie danych, także w transakcji. Wymagana jest
znajomość zapytania `SELECT` w zakresie #www[ćwiczenia 1][spotkania 1]: `WHERE`, `ORDER BY`, funkcji agregujących
i `GROUP BY`.

#www[Części #ref(<roz-inner>, supplement: none)–#ref(<roz-dml>, supplement: none) zaczynają się od
przykładów w ramkach KROK.][Strony z materiałem zawierają przykłady w ramkach KROK.] Przykład należy
wykonać i porównać wynik z opisem pod ramką. #www[Po przykładach następują zadania rozwiązywane
samodzielnie.][Po stronie, do której są zadania, następuje moduł _Zadania_ z zadaniami
rozwiązywanymi samodzielnie.] Każde zadanie podaje wynik do sprawdzenia,
zwykle liczbę wierszy wyniku. Rozwiązania i odpowiedzi wpisuje się
#www[w kursie UPEL (@roz-oddanie[część])][w modułach _Zadania_ według zasad opisanych niżej na tej
stronie]. #www[Instrukcja zawiera][Spotkanie obejmuje] sześć zadań podstawowych
(1, 3, 4, 8, 10 i 11) i pięć zadań z gwiazdką (2, #box[5–7] i 9), które są trudniejsze
i nieobowiązkowe. Na zajęciach w pierwszej kolejności wykonuje się przykłady z ramek KROK i zadania
podstawowe. #www[@roz-bledy[Część] zestawia typowe komunikaty błędów.][Typowe komunikaty błędów
zestawia strona _Typowe błędy i pytania kontrolne_ na końcu sekcji.]

Po zakończeniu #www[ćwiczenia][spotkania] student potrafi:

- połączyć wiersze kilku tabel złączeniem wewnętrznym (`JOIN`) i lewostronnym (`LEFT JOIN`),
- znaleźć wiersze bez odpowiednika w innej tabeli, np. klientów bez zamówień,
- wyjaśnić, dlaczego po `LEFT JOIN` funkcja `count(*)` daje inny wynik niż `count(kolumna)`,
- użyć podzapytania w warunku `WHERE`,
- utworzyć tabelę z kluczem głównym, kluczami obcymi, ograniczeniami `NOT NULL`, `UNIQUE` i `CHECK`
  oraz wartością domyślną `DEFAULT` na podstawie opisu słownego,
- dodać kolumnę do istniejącej tabeli i usunąć tabelę,
- dodać, zmienić i usunąć wiersze oraz zatwierdzić albo wycofać zmiany w transakcji.

#outline(title: [Spis treści], depth: 1, indent: auto)

= Przygotowanie <roz-przygotowanie>

#www[Ćwiczenie wykonuje się w tym samym środowisku co ćwiczenie 1.][Spotkanie 2 wykorzystuje to samo
środowisko co spotkanie 1.] Zalecanym środowiskiem jest konsola
SQL w przeglądarce pod adresem
#link("https://kbzowski.github.io/bazy-danych/konsola/")[kbzowski.github.io/bazy-danych/konsola].
Pracę z instalatorem PostgreSQL i z Dockerem opisuje #www[część~0 instrukcji do ćwiczenia 1][rozdział _0. Środowisko pracy_ w module _Instrukcja do spotkania 1 (online)_ w sekcji
_Spotkanie 1_].

#www[Przykłady z @roz-ddl[części] i #ref(<roz-dml>, supplement: none)][Przykłady ze stron _Tworzenie tabel_
i _Modyfikacja danych_] tworzą tabele i zmieniają dane.
Bazę można w każdej chwili przywrócić do stanu początkowego. W konsoli służy do tego przycisk
_Przywróć bazę początkową_ (kliknięty dwa razy), a w programie pgAdmin i w Dockerze ponowne
wykonanie skryptu `sklep.sql` z katalogu `cwiczenia/baza` repozytorium. Po pierwszym kliknięciu
przycisk konsoli wyświetla napis _Kliknij ponownie, aby usunąć zmiany_. Drugie kliknięcie trzeba
wykonać w ciągu czterech sekund, w przeciwnym razie przycisk wraca do stanu wyjściowego, a baza
pozostaje bez zmian.

W programie pgAdmin kilka zaznaczonych poleceń jest wykonywanych jako jedna
transakcja (pojęcie transakcji objaśnia #www[@roz-dml[część]][strona _Modyfikacja danych_]). Błąd jednego z nich wycofuje
polecenia wykonane wcześniej, a kolejnych poleceń baza nie wykonuje. Karta _Data Output_ pokazuje
przy tym wynik tylko ostatniego zapytania. Dlatego w programie pgAdmin przykłady z kilkoma
poleceniami wykonuje się pojedynczo, polecenie po poleceniu.

#krok[
  W konsoli kliknij dwa razy przycisk _Przywróć bazę początkową_. Następnie wpisz na końcu pola
  _Zapytanie_ poniższe zapytanie, zaznacz je i wykonaj:

  ```sql
  SELECT count(*) FROM order_items;
  ```

  Po porównaniu wyniku z opisem poniżej usuń to zapytanie z pola.
]

Wynik to `102`. Tyle pozycji zamówień zawiera baza w stanie początkowym.

#www[Schemat bazy przypomniano na @rys-schemat[rysunku]. Złączenia opisane w tej instrukcji][Schemat bazy
przypomniano poniżej. Złączenia opisane na kolejnych stronach] korzystają
z powiązań zaznaczonych na nim liniami, czyli z par złożonych z klucza obcego i klucza głównego
tabeli, do której ten klucz się odwołuje. Na przykład kolumna `customer_id` tabeli `orders`
przechowuje wartość kolumny `id` tabeli `customers`.

#rysunek("rys-schemat", diagram(
  spacing: (15mm, 11mm),
  er((0, 0), tabela-er("customers", ("id  PK", "first_name", "last_name", "email", "city",
    "registered_on")), name: <cu>),
  er((1, 0), tabela-er("orders", ("id  PK", "customer_id  FK", "ordered_on", "status")), name: <or>),
  er((2, 0), tabela-er("order_items", ("order_id  PK, FK", "product_id  PK, FK", "quantity")),
    name: <oi>),
  er((2, 1), tabela-er("products", ("id  PK", "name", "category_id  FK", "price", "stock",
    "description")), name: <pr>),
  er((1, 1), tabela-er("categories", ("id  PK", "name")), name: <ca>),
  dedge(<or>, <cu>, "n?-1!"),
  dedge(<oi>, <or>, "n?-1!"),
  dedge(<oi>, <pr>, "n?-1!"),
  dedge(<pr>, <ca>, "n?-1?"),
), [Schemat bazy sklepu Mydło i Powidło w notacji kurzej stopki. PK oznacza klucz główny, FK klucz obcy.])

= Oddawanie rozwiązań <roz-oddanie>

Rozwiązania oddaje się w kursie UPEL, w sekcji _Spotkanie 2_. #www[Po każdej części, która zawiera
zadania,][Po każdej stronie, do której są zadania,] znajduje się w tej sekcji moduł _Zadania_, np. _Zadania: złączenia wewnętrzne_. Każde
zadanie ma w nim osobne pole odpowiedzi, które zawiera od początku komentarz z numerem zadania, np.
`-- zadanie 1`. Pod tym komentarzem wpisuje się wszystkie polecenia potrzebne do rozwiązania
zadania, każde zakończone średnikiem.

Wszystkie zadania poza zadaniem 10 wymagają też odpowiedzi. Treść takiego zadania zawiera
zdanie rozpoczynające się słowem _Odpowiedź_. Odpowiedź wpisuje się pod rozwiązaniem w komentarzu,
który zaczyna się od `-- odpowiedź:`; pole również zawiera ten komentarz od początku. Jest to wartość
odczytana z wyniku zapytania albo z komunikatu konsoli, np. nazwisko, nazwa produktu albo liczba.
Odpowiedź zapisuje się w jednej linii, a kilka wartości oddziela się przecinkami, chyba że treść
zadania podaje inny zapis.

```sql
-- zadanie 8
UPDATE ...;
SELECT ...;
-- odpowiedź: Produkt A, 125.00
```

Rozwiązania ocenia prowadzący. Zadanie jest zaliczone, gdy wynik zapytania, utworzone tabele
i dane są poprawne, a odpowiedź w komentarzu zgadza się z wynikiem. Przy ocenie obowiązują
następujące zasady:

- jeśli zadanie wymaga wyniku, oceniany jest wynik ostatniego zapytania `SELECT` w polu,
- kolumny wyniku występują w kolejności podanej w treści zadania, a nowe kolumny mają nazwy podane
  w treści (nadane słowem `AS`),
- kolejność wierszy ma znaczenie tylko w zadaniach, które wymagają sortowania,
- pole nie zawiera przykładów z ramek KROK ani zapytań pomocniczych.

Rozwiązania wygodnie jest najpierw zapisywać w konsoli, w polu _Zapytanie_, każde pod komentarzem
`-- zadanie N`, a po sprawdzeniu kopiować do pola odpowiedzi w kursie UPEL. Przykład z ramki KROK
wpisuje się na końcu pola _Zapytanie_, zaznacza, wykonuje, a następnie usuwa. Tak samo postępuje się
z zapytaniami pomocniczymi, np. z zapytaniem, które wyszukuje numery klientów i produktów potrzebne
w poleceniu `INSERT` albo sprawdza wynik polecenia `UPDATE`.

#krok[
  Jeżeli pole _Zapytanie_ zawiera rozwiązania #www[ćwiczenia 1][ze spotkania 1], zapisz je przyciskiem _Zapisz do pliku
  .sql_. Następnie usuń zawartość pola i wpisz w pierwszej linii komentarz `-- zadanie 1`.
]

Wyniki zadań #box[8–11] zależą od tego, co wykonano wcześniej. Ponowne
utworzenie istniejącej tabeli kończy się błędem, a polecenie `UPDATE` z zadania 8 wykonane drugi
raz podnosi ceny o kolejne 5%, bez komunikatu błędu. Aby poprawić rozwiązanie jednego z zadań #box[8–11],
należy przywrócić bazę początkową, a następnie zaznaczyć i wykonać rozwiązania od zadania 8
do poprawianego zadania włącznie. Odpowiedzi do tych zadań odczytuje się z wyników
uzyskanych w ten sposób. Jeśli zadania #box[8–11] zostały już wykonane, przed sprawdzeniem zadań #box[1–7]
również należy przywrócić bazę początkową.

Odpowiedzi w module _Zadania_ zapisują się przy przejściu do innej strony modułu. Do modułu można
wracać aż do oddania odpowiedzi. Termin oddania podaje kurs przy każdym module _Zadania_. Przycisk _Zapisz podejście_ na stronie ostatniego zadania
otwiera stronę _Podsumowanie podejścia_. Odpowiedzi oddaje się na tej stronie przyciskiem
_Zatwierdź wszystkie i zakończ_. Po oddaniu odpowiedzi nie można ich zmienić.

= Złączenia wewnętrzne: JOIN <roz-inner>

Dane jednego obiektu są w bazie często rozdzielone między kilka tabel. Wiersz tabeli `products` zawiera
numer kategorii (`category_id`), a jej nazwa znajduje się w tabeli `categories`. Złączenie (_join_)
tworzy z wierszy dwóch tabel wspólny wynik, w którym każdy wiersz zawiera kolumny obu tabel.

Działanie złączenia najłatwiej zobaczyć na złączeniu bez warunku, nazywanym iloczynem kartezjańskim
i zapisywanym `CROSS JOIN`. Każdy wiersz pierwszej tabeli zostaje w nim połączony z każdym wierszem
drugiej tabeli.

#krok[
  Połącz każdy produkt z każdą kategorią:

  ```sql
  SELECT p.name, c.name FROM products p CROSS JOIN categories c;
  ```
]

Wynik ma 180 wierszy, czyli 30 produktów razy 6 kategorii. Pierwsze wiersze łączą produkty z kategorią
`Elektronika`, także książki, np. `Wprowadzenie do baz danych | Elektronika`. Większość wierszy
wyniku łączy więc produkt z kategorią, do której nie należy. Litery `p` i `c` po nazwach tabel to
aliasy tabel, czyli krótkie nazwy używane w dalszej części zapytania. Zapis `p.name` oznacza kolumnę
`name` tabeli `products`, a `c.name` kolumnę `name` tabeli `categories`. Obie tabele mają kolumnę
o nazwie `name`, więc samo `name` byłoby niejednoznaczne.

Złączenie wewnętrzne `JOIN` (pełna nazwa `INNER JOIN`) pozostawia z takiego zestawienia tylko pary
wierszy, dla których prawdziwy jest warunek podany po słowie `ON`. Warunek porównuje zwykle klucz
obcy jednej tabeli z kluczem głównym drugiej.

#krok[
  Wypisz produkty z nazwami ich kategorii:

  ```sql
  SELECT p.name, c.name AS category
  FROM products p
  JOIN categories c ON c.id = p.category_id;
  ```
]

Wynik ma 29 wierszy, pierwszy to `Słuchawki bezprzewodowe | Elektronika`. Każdy produkt, który ma
kategorię, występuje w wyniku raz, razem z kategorią wskazaną przez jego `category_id`. Tabela
`products` ma jednak 30 wierszy. W wyniku brakuje produktu `Karta podarunkowa 100 zł`, który ma
w kolumnie `category_id` wartość `NULL`. Porównanie `c.id = NULL` nie jest prawdziwe dla żadnej
kategorii, więc złączenie wewnętrzne pomija ten produkt.

#www[Na @rys-join[rysunku] przedstawiono][Rysunek poniżej przedstawia] złączenie wewnętrzne na uproszczonych danych, czyli na trzech
produktach i trzech kategoriach. Warto zwrócić uwagę na to, czego brakuje w wyniku. Produkt C nie ma
pary, ponieważ ma w kolumnie `category_id` wartość `NULL`, a do kategorii Z nie należy żaden
produkt. Kolejność tabel w złączeniu
wewnętrznym nie wpływa na zbiór wierszy wyniku, a kolejność stron porównania w `ON` nie ma
znaczenia.

#rysunek("rys-join", diagram(
  spacing: (10mm, 8mm),
  er((0, 0), wezel("products", ("Produkt A, category_id = 1", "Produkt B, category_id = 2",
    "Produkt C, category_id = NULL")), name: <pr>),
  er((2, 0), wezel("categories", ("id = 1, Kategoria X", "id = 2, Kategoria Y", "id = 3, Kategoria Z")), name: <ca>),
  er((1, 1), wezel("wynik JOIN ... ON c.id = p.category_id", ("Produkt A | Kategoria X",
    "Produkt B | Kategoria Y")), name: <wy>),
  dedge(<pr>, <wy>, "-|>"),
  dedge(<ca>, <wy>, "-|>"),
), [Złączenie wewnętrzne na uproszczonych danych.])

Kolumnę, która występuje w kilku złączonych tabelach, np. `id`, poprzedza się nazwą tabeli albo jej
aliasem. Bez tego zapytanie kończy się komunikatem `column reference "id" is ambiguous`, czyli
„odwołanie do kolumny `id` jest niejednoznaczne” (#www[@roz-bledy[część]][zob. strona _Typowe błędy i pytania
kontrolne_]). W dalszych przykładach ze
złączeniami każdą kolumnę poprzedza alias tabeli, także wtedy, gdy nie jest to konieczne, ponieważ
ułatwia to odczytanie zapytania.

Złączenie można stosować razem z pozostałymi częściami zapytania. `WHERE`, `ORDER BY` i `GROUP BY`
działają na wierszach wyniku złączenia tak samo jak na wierszach jednej tabeli.

#krok[
  Wypisz zamówienia o statusie `nowe` razem z imieniem i nazwiskiem klienta, posortowane według
  daty zamówienia:

  ```sql
  SELECT o.id AS order_id, o.ordered_on, c.first_name, c.last_name
  FROM orders o
  JOIN customers c ON c.id = o.customer_id
  WHERE o.status = 'nowe'
  ORDER BY o.ordered_on;
  ```
]

Wynik ma sześć wierszy, pierwszy to `1 | 2025-01-26 | Adam | Pawłowski`. Kolumna `customer_id`
nie występuje w wyniku, choć służy do złączenia. Warunek w `ON` określa, które wiersze tworzą parę,
a `WHERE` wybiera spośród tych par wiersze do wyniku.

Tabela pozycji zamówień `order_items` zawiera numery produktów i zamówień oraz liczbę sztuk, ale
nie zawiera nazwy ani ceny produktu. Nazwę i cenę
produktu odczytuje się złączeniem z tabelą `products`, a datę zamówienia złączeniem z tabelą
`orders`. Kolejne tabele dołącza się następnymi słowami `JOIN`, każde z własnym warunkiem `ON`.

#krok[
  Wypisz pozycje zamówienia nr~2 z datą zamówienia oraz nazwą i ceną produktu:

  ```sql
  SELECT oi.order_id, o.ordered_on, p.name, oi.quantity, p.price
  FROM order_items oi
  JOIN products p ON p.id = oi.product_id
  JOIN orders o ON o.id = oi.order_id
  WHERE oi.order_id = 2
  ORDER BY p.name;
  ```
]

Wynik ma cztery wiersze, pierwszy to `2 | 2025-02-20 | Kabel USB-C 2 m | 2 | 29.99`. Dane
klienta, który złożył zamówienie, odczytuje się w ten sam sposób, kolejnym złączeniem z tabelą
`customers` z warunkiem
`c.id = o.customer_id`. Tym złączeniom odpowiadają na #www[@rys-schemat[rysunku]][schemacie bazy (strona _Wprowadzenie_)] linie łączące tabelę
`order_items` z tabelami `products` i `orders` oraz tabelę `orders` z tabelą `customers`.

#zadanie("1")[Wypisz zamówienia klientów z Krakowa: numer zamówienia, datę zamówienia, nazwisko
klienta i status (kolumny `order_id`, `ordered_on`, `last_name`, `status`). Posortuj wynik rosnąco
według daty zamówienia. Odpowiedź: nazwisko klienta z Krakowa, który złożył najwięcej
zamówień.][9 wierszy.]

#zadanie("2*")[Wypisz bez powtórzeń produkty kupione przez klientów z Krakowa: nazwę i cenę produktu
(kolumny `name`, `price`). Posortuj wynik rosnąco według nazwy. Zapytanie łączy cztery tabele.
Odpowiedź: nazwa najtańszego produktu w wyniku.][17 wierszy.]


= Złączenia zewnętrzne i podzapytania <roz-left>

== Złączenie lewostronne: LEFT JOIN

Złączenie zewnętrzne lewostronne `LEFT JOIN` (pełna nazwa `LEFT OUTER JOIN`) zachowuje wszystkie
wiersze tabeli zapisanej przed słowami `LEFT JOIN`, czyli lewej. Wiersz lewej tabeli, który ma parę,
występuje w wyniku tak jak w złączeniu wewnętrznym. Wiersz lewej tabeli bez pary występuje w wyniku raz,
a w kolumnach prawej tabeli ma wartości `NULL`. Przy złączeniu tabel `customers` i `orders`
w wyniku pozostają więc także klienci, którzy nie złożyli żadnego zamówienia.

#krok[
  Wypisz wszystkich klientów razem z numerami ich zamówień:

  ```sql
  SELECT c.first_name, c.last_name, o.id AS order_id
  FROM customers c
  LEFT JOIN orders o ON o.customer_id = c.id
  ORDER BY c.last_name;
  ```
]

Wynik ma 47 wierszy. Każde z 40 zamówień tworzy jeden wiersz, a siedmiu klientów bez zamówień tworzy
po jednym wierszu z `NULL` w kolumnie `order_id`, np. `Wojciech | Jabłoński | NULL`. Klient z kilkoma
zamówieniami występuje w tylu wierszach, ile ma zamówień. Złączenie wewnętrzne dałoby 40 wierszy
i pominęłoby klientów, którzy nie mają zamówień.

Wartość `NULL` w kolumnie klucza prawej tabeli oznacza więc wiersz lewej tabeli bez pary. Warunek
`IS NULL` w `WHERE` pozostawia tylko takie wiersze.

#krok[
  Wypisz klientów, którzy nie złożyli żadnego zamówienia:

  ```sql
  SELECT c.first_name, c.last_name
  FROM customers c
  LEFT JOIN orders o ON o.customer_id = c.id
  WHERE o.id IS NULL;
  ```
]

Wynik ma siedem wierszy. Warunek sprawdza kolumnę `o.id`, czyli klucz główny tabeli `orders`, który
w istniejącym zamówieniu nigdy nie jest `NULL`. Wartość `NULL` w tej kolumnie może więc pochodzić
wyłącznie ze złączenia. Gdy klucz główny prawej tabeli składa się z kilku kolumn, jak w tabeli
`order_items`, która nie ma kolumny `id`, warunek `IS NULL` sprawdza jedną z nich, np.
`oi.order_id`.

Złączenie zewnętrzne zmienia wynik funkcji agregujących. Funkcja `count(*)` liczy wiersze grupy,
a funkcja `count(kolumna)` tylko wiersze, w których kolumna nie jest `NULL` (#www[ćwiczenie 1][spotkanie 1]).

#krok[
  Policz zamówienia każdego klienta na dwa sposoby:

  ```sql
  SELECT c.last_name, count(*) AS all_rows, count(o.id) AS order_count
  FROM customers c
  LEFT JOIN orders o ON o.customer_id = c.id
  GROUP BY c.id, c.last_name
  ORDER BY order_count, c.last_name;
  ```
]

Wynik ma 25 wierszy, po jednym dla każdego klienta. Pierwszy to `Jabłoński | 1 | 0`. Klient bez
zamówień ma po złączeniu jeden wiersz z `NULL` w kolumnach zamówienia, dlatego `count(*)` daje 1,
a `count(o.id)` daje 0. Poprawną liczbę zamówień daje tylko `count(o.id)`. Grupowanie według `c.id`
zapobiega połączeniu w jedną grupę dwóch klientów o tym samym nazwisku. Kolumnę `c.last_name`
dopisano do `GROUP BY`, ponieważ występuje w `SELECT`.

#zadanie("3")[Wypisz produkty, których nie zamówił żaden klient: nazwę i liczbę sztuk w magazynie
(kolumny `name`, `stock`). Posortuj wynik rosnąco według nazwy. Odpowiedź: łączna liczba sztuk tych
produktów w magazynie.][4 wiersze.]

#zadanie("4")[Policz produkty w każdej kategorii, także w kategoriach bez produktów (kolumny
`category`, `product_count`). Posortuj wynik rosnąco według nazwy kategorii. Odpowiedź: nazwa
kategorii bez produktów oraz liczba, którą dla tej kategorii dałaby funkcja `count(*)`.][6 wierszy.]

#zadanie("5*")[Oblicz wartość każdego zamówienia o statusie `dostarczone`, czyli sumę iloczynów
liczby sztuk i ceny produktu z tabeli `products` (cena aktualna, a nie cena z dnia zamówienia):
numer zamówienia, nazwisko klienta i wartość (kolumny `order_id`, `last_name`, `total`). Posortuj
wynik malejąco według wartości, a przy równej wartości rosnąco według numeru zamówienia. Odpowiedź:
nazwisko klienta i wartość najdroższego zamówienia.][17 wierszy.]

#zadanie("6*")[Dla każdego produktu z kategorii `Dom i ogród` podaj łączną liczbę sprzedanych sztuk
(kolumny `name`, `sold`). Produkt, którego nie sprzedano, ma w kolumnie `sold` wartość 0, a nie
`NULL`. Funkcja `coalesce(x, y)` zwraca `x`, a gdy `x` jest `NULL`, zwraca `y`. Posortuj wynik
malejąco według liczby sztuk, a przy równej liczbie rosnąco według nazwy. W warunku użyj nazwy
kategorii (`'Dom i ogród'`) zamiast jej numeru. Odpowiedź: nazwy produktów, których nie
sprzedano.][5 wierszy.]

== Podzapytania <roz-podzapytania>

Podzapytanie to zapytanie `SELECT` zapisane w nawiasie wewnątrz innego zapytania. Baza oblicza
najpierw podzapytanie, a jego wynik wykorzystuje w zapytaniu zewnętrznym. Podzapytanie, które
zwraca jedną kolumnę, stosuje się z operatorem `IN`. Warunek `kolumna IN (podzapytanie)` jest
prawdziwy, gdy wartość kolumny występuje w wyniku podzapytania. Wynik podzapytania, które zwraca
jedną wartość, można też porównać z kolumną operatorem `=`. Gdy takie podzapytanie zwróci więcej
niż jeden wiersz, zapytanie kończy się komunikatem
`more than one row returned by a subquery used as an expression`.

#krok[
  Wypisz klientów, którzy mają zamówienie o statusie `nowe`:

  ```sql
  SELECT first_name, last_name FROM customers
  WHERE id IN (SELECT customer_id FROM orders WHERE status = 'nowe')
  ORDER BY last_name;
  ```
]

Wynik ma sześć wierszy, pierwszy to `Magdalena | Kamińska`. Podzapytanie zwraca numery klientów
z tabeli `orders`. Klient z kilkoma pasującymi zamówieniami występuje w wyniku tylko raz, ponieważ
zapytanie zewnętrzne odczytuje wiersze tabeli `customers`, a podzapytanie jedynie je filtruje.
Złączenie tych tabel dałoby jeden wiersz dla każdego pasującego zamówienia. W danych sklepu każdy
z sześciu klientów ma jedno zamówienie o statusie `nowe`, więc złączenie również daje sześć wierszy.
Dla statusu `dostarczone` złączenie daje 17 wierszy, a podzapytanie 10.

#zadanie("7*")[Wypisz klientów, którzy kupili co najmniej jeden produkt z kategorii `Dom i ogród`:
imię, nazwisko i datę rejestracji (kolumny `first_name`, `last_name`, `registered_on`). Użyj
podzapytania z operatorem `IN`; podzapytanie może zawierać złączenia. W warunku użyj nazwy
kategorii zamiast jej numeru. Posortuj wynik rosnąco według nazwiska. Odpowiedź: nazwisko klienta z najwcześniejszą datą rejestracji
w wyniku.][10 wierszy.]


= Tworzenie tabel <roz-ddl>

Polecenie `CREATE TABLE` tworzy tabelę. Dla każdej kolumny podaje się nazwę, typ i ograniczenia,
czyli reguły, które baza sprawdza przy każdym dodaniu i zmianie wiersza. Polecenia tworzące
i zmieniające strukturę bazy nazywa się poleceniami DDL (_Data Definition Language_, język definicji
danych).

Typy kolumn bazy sklepu opisano #www[w ćwiczeniu 1][na spotkaniu 1]. Tabela poniżej uzupełnia je o typy używane #www[w tej
instrukcji][na tym spotkaniu].

#table(
  columns: (auto, 1fr),
  table.header[Typ][Zawartość],
  [`smallint`], [liczba całkowita o mniejszym zakresie niż `integer` (do 32~767)],
  [`boolean`], [wartość logiczna `true` albo `false`],
  [`timestamptz`], [data z godziną (pełna nazwa `timestamp with time zone`); funkcja `now()` zwraca
    w tym typie bieżącą chwilę],
)

Ograniczenia i wartość domyślną zapisuje się po typie kolumny:

- `PRIMARY KEY` ustanawia klucz główny; wartości nie mogą się powtarzać ani być `NULL`,
- `NOT NULL` nie dopuszcza wartości `NULL`,
- `UNIQUE` nie dopuszcza powtórzeń wartości; `NULL` może wystąpić w wielu wierszach,
- `DEFAULT wartość` podaje wartość wpisywaną, gdy polecenie dodające wiersz pomija kolumnę,
- `CHECK (warunek)` dopuszcza tylko wiersze, dla których warunek nie jest fałszywy, czyli jest
  prawdziwy albo nieznany (np. gdy kolumna zawiera `NULL`),
- `REFERENCES tabela (kolumna)` ustanawia klucz obcy.

Zapis `GENERATED ALWAYS AS IDENTITY` sprawia, że baza sama nadaje kolejne numery w kolumnie, zwykle
w kluczu głównym, i nie przyjmuje numeru podanego w poleceniu.

Polecenie `INSERT INTO` dodaje wiersze. Po nazwie tabeli podaje się w nawiasie listę kolumn, a po
słowie `VALUES` wartości kolejnych wierszy, w tej samej kolejności co kolumny. Pominięte kolumny
otrzymują wartość domyślną albo `NULL`.

#krok[
  Utwórz tabelę dostawców, dodaj dwóch dostawców i odczytaj zawartość tabeli:

  ```sql
  CREATE TABLE suppliers (
      id     integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
      name   varchar(100) NOT NULL UNIQUE,
      city   varchar(50),
      active boolean NOT NULL DEFAULT true
  );
  INSERT INTO suppliers (name, city) VALUES
      ('Hurtownia Elektro', 'Kraków'),
      ('Książnica', 'Łódź');
  SELECT * FROM suppliers;
  ```
]

W panelu _Tabele_ pojawia się tabela `suppliers`. Kolumna `name` jest wymagana i nie może się
powtarzać, kolumna `city` dopuszcza `NULL`, a kolumna `active` ma wartość domyślną `true`. Dla
polecenia `INSERT` konsola wyświetla komunikat _Polecenie wykonane, liczba zmienionych wierszy: 2_;
w programie pgAdmin tę samą informację pokazuje karta _Messages_. Zapytanie zwraca dwa wiersze,
pierwszy to `1 | Hurtownia Elektro | Kraków | true`. Baza nadała numery 1 i 2, a w kolumnie
`active` wpisała wartość domyślną.

#krok[
  Wykonaj kolejno trzy polecenia, które naruszają ograniczenia tabeli:

  ```sql
  INSERT INTO suppliers (name, city) VALUES ('Hurtownia Elektro', 'Poznań');
  INSERT INTO suppliers (city) VALUES ('Poznań');
  INSERT INTO suppliers (id, name) VALUES (10, 'Sport-Hurt');
  ```
]

Każde polecenie kończy się błędem i nie dodaje wiersza:

- `duplicate key value violates unique constraint "suppliers_name_key"`: nazwa się powtarza
  (`UNIQUE`); baza nadała ograniczeniu nazwę złożoną z nazwy tabeli, nazwy kolumny i przyrostka
  `key`,
- `null value in column "name" of relation "suppliers" violates not-null constraint`: brak nazwy
  (`NOT NULL`),
- `cannot insert a non-DEFAULT value into column "id"`: kolumna `GENERATED ALWAYS` nie przyjmuje
  wartości podanej w poleceniu.

Klucz obcy tworzy się słowem `REFERENCES`. Klucz obcy przyjmuje tylko wartości, które występują we
wskazanej kolumnie, albo `NULL`, gdy kolumna nie ma ograniczenia `NOT NULL`. Nie pozwala też
usunąć wiersza, na który wskazują inne wiersze. Tak zapisano tabelę `order_items` w skrypcie
`sklep.sql`:

```sql
CREATE TABLE order_items (
    order_id   integer REFERENCES orders (id),
    product_id integer REFERENCES products (id),
    quantity   integer NOT NULL CHECK (quantity > 0),
    PRIMARY KEY (order_id, product_id)
);
```

Ograniczenie dotyczące kilku kolumn, tu klucz główny złożony z dwóch kolumn, zapisuje się jako
osobny element po ostatniej kolumnie, po przecinku. Tak samo zapisuje się ograniczenie `UNIQUE (a, b)`,
które zabrania powtórzenia pary wartości, a pojedyncze wartości dopuszcza wielokrotnie.

Polecenie `ALTER TABLE` zmienia istniejącą tabelę, np. dodaje kolumnę (`ADD COLUMN`). Polecenie
`DROP TABLE` usuwa tabelę razem z danymi.

#krok[
  Dodaj kolumnę z numerem telefonu, odczytaj zawartość tabeli, a następnie usuń tabelę:

  ```sql
  ALTER TABLE suppliers ADD COLUMN phone varchar(20);
  SELECT * FROM suppliers;
  DROP TABLE suppliers;
  ```
]

Nowa kolumna `phone` ma w obu wierszach wartość `NULL`. Po wykonaniu kroku baza nie zawiera już
tabeli `suppliers`. Tabeli, na którą wskazuje klucz obcy innej tabeli, nie można usunąć samym
poleceniem `DROP TABLE`, np. próba usunięcia tabeli `categories` kończy się komunikatem
`cannot drop table categories because other objects depend on it`. Dlatego tabele powiązane
usuwa się w kolejności odwrotnej do tworzenia.


= Modyfikacja danych <roz-dml>

Polecenia `INSERT`, `UPDATE` i `DELETE` dodają, zmieniają i usuwają wiersze. Nazywa się je poleceniami
DML (_Data Manipulation Language_, język manipulacji danymi). Każde z nich może zakończyć się częścią
`RETURNING`, która, tak jak zapytanie `SELECT`, zwraca wskazane kolumny wierszy dodanych,
zmienionych albo usuniętych przez polecenie.

#krok[
  Dodaj kategorię i odczytaj numer nadany przez bazę:

  ```sql
  INSERT INTO categories (name) VALUES ('Motoryzacja') RETURNING id, name;
  ```
]

Wynik to `7 | Motoryzacja`. Numer kategorii nadała baza, a `RETURNING` pozwala go odczytać bez
osobnego zapytania.

Polecenie `UPDATE` zmienia wartości w wierszach spełniających warunek `WHERE`. Po słowie `SET`
podaje się kolumny i ich nowe wartości. Nowa wartość może być wyrażeniem obliczanym z bieżącej
wartości.

#krok[
  Zwiększ o 10 liczbę sztuk produktu nr~6 w magazynie:

  ```sql
  UPDATE products SET stock = stock + 10 WHERE id = 6 RETURNING name, stock;
  ```
]

Wynik to `Powerbank 20000 mAh | 10`. Przed zmianą produkt miał 0 sztuk w magazynie.

Polecenie `DELETE FROM` usuwa wiersze spełniające warunek `WHERE`. Polecenia `UPDATE` i `DELETE`
bez `WHERE` dotyczą wszystkich wierszy tabeli.

#krok[
  Wykonaj kolejno dwa polecenia usuwające kategorie:

  ```sql
  DELETE FROM categories WHERE name = 'Elektronika';
  DELETE FROM categories WHERE name = 'Motoryzacja';
  ```
]

#block[
  #set par(justify: false)
  Pierwsze polecenie kończy się komunikatem
  `update or delete on table "categories" violates foreign key constraint "products_category_id_fkey" on table "products"`,
  ponieważ do kategorii `Elektronika` należą produkty, a klucz obcy `category_id` tabeli `products`
  nie pozwala usunąć kategorii, na którą wskazują.
]
Drugie polecenie usuwa jeden wiersz, czyli kategorię `Motoryzacja` dodaną w pierwszym kroku #www[tej
części][na tej stronie].

Transakcja to grupa poleceń, które baza wykonuje w całości albo wcale. Polecenie `BEGIN` rozpoczyna
transakcję, `COMMIT` zatwierdza wszystkie zmiany, a `ROLLBACK` je wycofuje. Jeżeli polecenie
wewnątrz transakcji zakończy się błędem, baza odrzuca kolejne polecenia aż do końca transakcji,
a `COMMIT` wycofuje wtedy wszystkie zmiany. W konsoli polecenie wykonane bez `BEGIN` stanowi osobną transakcję, którą baza zatwierdza od razu
po jego wykonaniu.

#krok[
  Wykonaj w transakcji polecenie `UPDATE` bez warunku `WHERE` i wycofaj je:

  ```sql
  SELECT count(*) FROM products WHERE stock > 0;
  BEGIN;
  UPDATE products SET stock = 0;
  SELECT count(*) FROM products WHERE stock > 0;
  ROLLBACK;
  SELECT count(*) FROM products WHERE stock > 0;
  ```
]

Polecenie `UPDATE` zmienia 30 wierszy, czyli wszystkie produkty, a drugie zapytanie zwraca 0.
Ostatnie zapytanie zwraca tę samą liczbę co pierwsze, ponieważ `ROLLBACK` przywrócił stan sprzed
`BEGIN`. Bez transakcji przywrócenie danych wymagałoby kopii zapasowej. Przed wykonaniem
polecenia `UPDATE` albo `DELETE` warto sprawdzić zapytaniem `SELECT` z tym samym warunkiem `WHERE`,
których wierszy dotyczy zmiana.

#zadanie("8")[Podnieś o 5% ceny wszystkich produktów z kategorii `Dom i ogród`. Nową cenę zaokrąglij
do pełnych groszy funkcją `round(wartość, 2)`. W warunku użyj nazwy kategorii zamiast jej numeru, np.
w podzapytaniu, które zwraca numer kategorii. Następnie wypisz nazwy i ceny produktów tej kategorii (kolumny `name`, `price`).
Posortuj wynik malejąco według ceny. Odpowiedź: nazwa i nowa cena najdroższego produktu w tej
kategorii.][5 wierszy.]

#zadanie("9*")[Usuń z bazy zamówienia o statusie `anulowane` razem z ich pozycjami. Polecenia
`DELETE` usuwające pozycje i zamówienia wykonaj w jednej transakcji zakończonej poleceniem `COMMIT`.
Odpowiedź: liczba usuniętych pozycji zamówień, odczytana z komunikatu wyświetlonego po poleceniu
`DELETE`, które usuwa pozycje.][polecenia nie zwracają wierszy.]


= Projekt: opinie o produktach <roz-projekt>

Sklep wprowadza opinie klientów o produktach. W opisie tabeli w zadaniu 10 kolumna, która
przechowuje numer z innej tabeli (np. numer klienta albo numer produktu), jest kluczem obcym do tej
tabeli i ma ten sam typ co kolumna, na którą wskazuje (w tabelach sklepu `integer`). Kolumna „numerowana przez bazę” ma zapis
`GENERATED ALWAYS AS IDENTITY`, a kolumna wymagana ma ograniczenie `NOT NULL`.

#zadanie("10")[Utwórz tabelę `reviews` o kolumnach:
- `id`: liczba całkowita numerowana przez bazę, klucz główny,
- `customer_id`: numer autora opinii z tabeli `customers`, wymagany,
- `product_id`: numer ocenianego produktu z tabeli `products`, wymagany,
- `rating`: ocena, liczba całkowita od 1 do 5 (typ `smallint`), wymagana,
- `content`: treść opinii, tekst bez ograniczenia długości (typ `text`), nieobowiązkowa,
- `created_at`: data i godzina dodania opinii (typ `timestamptz`), wymagana, domyślnie bieżąca
  chwila.
Klient może wystawić danemu produktowi najwyżej jedną opinię.#www[][ Znaczenie określeń „numerowana
przez bazę” i „wymagana” oraz zapis kluczy obcych objaśnia strona _Projekt: opinie o produktach_.]][polecenie nie zwraca wierszy.]

#zadanie("11")[Dodaj dwie opinie wystawione przez dwóch różnych klientów z Krakowa. Każda opinia
dotyczy produktu kupionego przez jej autora (zamówienie o dowolnym statusie). Zakupy klientów ustal
zapytaniem pomocniczym, którego nie umieszczaj w polu odpowiedzi. Zapytanie łączy tabele `customers`,
`orders`, `order_items` i `products` w sposób opisany pod ostatnim przykładem #www[z @roz-inner[części]][na stronie _Złączenia
wewnętrzne (JOIN)_]. Ocenę i treść opinii dobierz samodzielnie. Następnie wypisz dla każdego
ocenionego produktu nazwę, średnią ocenę zaokrągloną do dwóch miejsc po przecinku i liczbę opinii
(kolumny `name`, `avg_rating`, `review_count`). Posortuj wynik rosnąco według nazwy. Odpowiedź: pary
`nazwisko: produkt` (autor opinii i oceniony produkt z wyniku zapytania pomocniczego) oddzielone
średnikami, np. `Nazwisko A: Produkt A; Nazwisko B: Produkt C`.][tyle wierszy, ile różnych produktów
oceniono.]

#krok[
  Po rozwiązaniu zadań kliknij dwa razy przycisk _Przywróć bazę początkową_. Następnie zaznacz
  i wykonaj po kolei rozwiązania zadań od zadania 8 do zadania 11.
]

Żadne polecenie nie powinno kończyć się błędem, a liczby wierszy i wyniki powinny zgadzać się
z treścią zadań i odpowiedziami. Rozwiązania oddaje się w modułach _Zadania_ w kursie UPEL
(#www[@roz-oddanie[część]][zob. strona _Wprowadzenie_]) do terminu podanego w kursie. Zadania nierozwiązane na zajęciach można
dokończyć po zajęciach. Ocena zależy od liczby zaliczonych zadań podstawowych.

= Typowe błędy <roz-bledy>

Typowe komunikaty błędów zestawiono w tabeli poniżej.

#table(
  columns: (1.2fr, 1fr, 1fr),
  table.header[Komunikat][Przyczyna][Poprawka],
  [`column reference "id" is ambiguous`], [kolumna o tej nazwie występuje w kilku złączonych
    tabelach], [poprzedzić kolumnę aliasem tabeli, np. `p.id`],
  [`missing FROM-clause entry for table "c"`], [alias tabeli, którego nie zdefiniowano w `FROM`
    ani~w~`JOIN`], [dodać tabelę z aliasem albo poprawić alias],
  [`syntax error at or near "WHERE"`], [`JOIN` bez warunku `ON`], [dopisać `ON` z warunkiem
    złączenia],
  [`relation "reviews" already exists`], [ponowne wykonanie `CREATE TABLE`], [przywrócić bazę
    początkową i wykonać ponownie rozwiązania od zadania 8 (#www[@roz-oddanie[część]][zob. strona _Wprowadzenie_])],
  [`violates foreign key constraint`], [wartość klucza obcego bez odpowiednika albo usuwany wiersz
    wskazywany przez inne wiersze], [sprawdzić wartość; najpierw usunąć wiersze wskazujące],
  [`current transaction is aborted, commands ignored until end of transaction block`],
    [wcześniejsze polecenie transakcji zakończyło się błędem], [wykonać `ROLLBACK`, poprawić polecenie
    i powtórzyć transakcję od `BEGIN`],
  [`violates check constraint`], [wartość niezgodna z warunkiem `CHECK`], [poprawić wartość],
  [`violates unique constraint`], [powtórzona wartość kolumny `UNIQUE` albo klucza głównego],
    [podać inną wartość],
  [`cannot insert a non-DEFAULT value into column "id"`], [wartość podana dla kolumny
    `GENERATED ALWAYS AS IDENTITY`], [pominąć kolumnę na liście kolumn],
)

Niektóre błędy nie powodują komunikatu i są widoczne tylko jako błędny wynik. Należą do nich:

- złączenie wewnętrzne tam, gdzie potrzebne jest zewnętrzne (brak wierszy bez pary),
- `count(*)` po `LEFT JOIN` (wynik 1 zamiast 0),
- złączenie bez właściwego warunku `ON` (wiersze powielone),
- `UPDATE` albo `DELETE` bez `WHERE` (zmiana albo usunięcie wszystkich wierszy).

= Pytania kontrolne

Pytania służą do samodzielnego sprawdzenia wiadomości; odpowiedzi się nie oddaje.

+ Czym różni się wynik złączenia `JOIN` od `LEFT JOIN` dla tabel `customers` i `orders`? Ile wierszy
  daje każde z nich i dlaczego?
+ Dlaczego produkt `Karta podarunkowa 100 zł` nie występuje w wyniku złączenia wewnętrznego tabel
  `products` i `categories`?
+ Dlaczego po `LEFT JOIN` funkcja `count(*)` daje dla klienta bez zamówień wynik 1? Jakiego wywołania
  funkcji `count` należy użyć zamiast `count(*)`?
+ Kiedy klient może pojawić się w wyniku kilka razy przy złączeniu, a tylko raz przy podzapytaniu
  z operatorem `IN`?
+ Dlaczego nie można usunąć kategorii `Elektronika`? Co stanie się przy próbie usunięcia
  zamówienia, które ma pozycje?
+ Co robi polecenie `ROLLBACK` i dlaczego polecenie `UPDATE` bez `WHERE` warto wykonać w transakcji?


#ramka("DOKUMENTACJA", accent, accent-light)[
  #set text(9.5pt)
  Dokumentacja PostgreSQL 18 opisuje złączenia w rozdziale
  #link("https://www.postgresql.org/docs/18/queries-table-expressions.html")[Table Expressions],
  podzapytania w rozdziale
  #link("https://www.postgresql.org/docs/18/functions-subquery.html")[Subquery Expressions],
  tworzenie tabel w rozdziale #link("https://www.postgresql.org/docs/18/ddl.html")[Data Definition],
  a modyfikację danych w rozdziale #link("https://www.postgresql.org/docs/18/dml.html")[Data
  Manipulation].
]
