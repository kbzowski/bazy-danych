#import "szablon.typ": *
#set document(title: "Zapytania do jednej tabeli i agregacja", author: "Bazy danych")
#show: cwiczenie.with(tytul: "Zapytania do jednej tabeli i agregacja")

// tabela w diagramie schematu: nazwa i lista kolumn
#let tabela-er(nazwa, kolumny) = block(width: 3.6cm)[
  #text(weight: "bold", size: 9pt)[#nazwa]
  #v(-5pt)
  #line(length: 100%, stroke: 0.5pt + accent)
  #v(-5pt)
  #set align(left)
  #text(font: mono, size: 7.5pt, kolumny.join(linebreak()))
]

Instrukcja wprowadza w język SQL na przykładzie bazy danych sklepu internetowego Mydło i Powidło sp. z o.o.. Obejmuje odczyt
danych z jednej tabeli: wybór kolumn, filtrowanie wierszy warunkami, sortowanie, ograniczanie liczby
wierszy wyniku oraz obliczenia na grupach wierszy. Wcześniejsza znajomość baz danych nie jest wymagana.

#pojecie("SQL")[Structured Query Language, język zapytań do relacyjnych baz danych. Polecenie SQL
opisuje, jakie dane mają zostać odczytane lub zmienione, a sposób ich wyszukania wybiera system bazy
danych. Polecenie, które odczytuje dane, nazywa się zapytaniem (_query_).]

Części od 3 do 7 zaczynają się od przykładów w ramkach KROK. Przykład należy wykonać i porównać
wynik z opisem pod ramką. Po przykładach następują zadania w ramkach ZADANIE, rozwiązywane
samodzielnie z użyciem konstrukcji poznanych w przykładach. Każde zadanie podaje wynik do sprawdzenia: liczbę wierszy
i pierwszy wiersz wyniku, a czasem także kolejne wiersze. W zapisie wiersza wartości kolejnych
kolumn oddzielono znakiem `|`, który nie należy do wyniku; w konsoli każda wartość znajduje się
w osobnej kolumnie tabeli. Instrukcja zawiera 19 zadań podstawowych i cztery zadania z gwiazdką
(9, 12, 22 i 23), które są trudniejsze i nieobowiązkowe. @roz-zadania[Część] zawiera zadania łączące materiał
z całej instrukcji, a @roz-podsumowanie[część] zestawia budowę zapytania i typowe komunikaty błędów. Rozwiązania zapisuje się w jednym
pliku tekstowym, a w kursie UPEL oddaje się jego treść albo sam plik (@roz-oddanie[część]).

Po zakończeniu ćwiczenia student potrafi:

- odczytać schemat bazy: tabele, kolumny, klucze główne i obce oraz typy powiązań między tabelami,
- napisać zapytanie `SELECT`, które wybiera kolumny i oblicza wyrażenia,
- wybrać wiersze warunkami z operatorami `AND`, `OR`, `IN`, `BETWEEN`, `LIKE` i `IS NULL`,
- posortować wynik, ograniczyć liczbę wierszy i usunąć powtórzenia,
- policzyć liczbę wierszy, sumę, średnią, minimum i maksimum, także osobno dla grup wierszy,
- wyjaśnić, dlaczego porównanie z `NULL` operatorem `=` nie zwraca wierszy i w jakiej logicznej kolejności baza
  przetwarza części zapytania.

#outline(title: [Spis treści], depth: 1, indent: auto)

= Środowisko pracy <roz-srodowisko>

Zapytania z instrukcji można wykonać na trzy sposoby. Każdy korzysta z systemu PostgreSQL 18 i tej
samej bazy, więc wyniki są identyczne. Wyjątkiem może być kolejność sortowania tekstu z polskimi
literami, która zależy od ustawień regionalnych serwera. Serwer z instalatora może też wyświetlać
komunikaty błędów po polsku. Wystarczy wybrać jeden sposób.

#pojecie("PostgreSQL")[System zarządzania relacyjną bazą danych o otwartym kodzie źródłowym (_open
source_), rozwijany pod tą nazwą od 1996 roku. Wywodzi się z projektu POSTGRES Uniwersytetu
Kalifornijskiego w Berkeley.
Przechowuje dane w tabelach i wykonuje na nich polecenia SQL. Instrukcja korzysta z wersji 18.]

#table(
  columns: (auto, 1fr, 1.3fr),
  table.header[Sposób][Co trzeba zainstalować][Przeznaczenie],
  [konsola SQL w przeglądarce], [nic], [sposób zalecany, wystarcza do wykonania wszystkich zadań],
  [instalator PostgreSQL], [serwer PostgreSQL i program pgAdmin], [praca na pełnym serwerze bazy
    danych, także po zakończeniu kursu],
  [Docker], [Docker Desktop], [dla osób, które już używają Dockera],
)

Przy pracy w konsoli w przeglądarce opis instalatora i Dockera w tej części oraz
@roz-psql[część] można pominąć.

Pliki `sklep.sql` (skrypt tworzący bazę) i `docker-compose.yml` znajdują się w katalogu
`cwiczenia/baza` repozytorium
#link("https://github.com/kbzowski/bazy-danych")[github.com/kbzowski/bazy-danych]. Konsola
w przeglądarce wczytuje skrypt automatycznie, więc przy pracy w konsoli nie trzeba go pobierać.
Aby pobrać repozytorium, należy na jego stronie kliknąć przycisk _Code_, wybrać polecenie
_Download ZIP_ i rozpakować pobrane archiwum.

== Konsola SQL w przeglądarce

Konsola SQL to strona internetowa, która uruchamia bazę PostgreSQL w przeglądarce. Jest dostępna pod
adresem #link("https://kbzowski.github.io/bazy-danych/konsola/")[kbzowski.github.io/bazy-danych/konsola]. Baza działa w całości na komputerze użytkownika, więc zapytania nie są wysyłane
na żaden serwer.

#pojecie("PGlite")[Wersja systemu PostgreSQL przygotowana do działania w przeglądarce internetowej.
Wykonuje te same polecenia SQL co pełny serwer PostgreSQL.]

#krok[
  Otwórz stronę konsoli w przeglądarce. Poczekaj, aż w nagłówku strony pojawi się napis „Baza
  gotowa”. Usuń zawartość pola _Zapytanie_ i wpisz:

  ```sql
  SELECT version();
  ```

  Kliknij przycisk _Uruchom_ albo naciśnij klawisze Ctrl+Enter.
]

Pod polem _Zapytanie_ pojawia się wynik: jeden wiersz z opisem wersji, który zaczyna się od
`PostgreSQL 18.6 (PGlite 0.5.15)`. Funkcja to nazwana operacja, która oblicza i zwraca wartość;
argumenty podaje się w nawiasie po nazwie. Funkcja `version()` nie ma argumentów i zwraca opis
wersji systemu bazy danych.

Układ konsoli pokazano na @rys-konsola[rysunku]. Panel _Tabele_ po lewej stronie wymienia tabele bazy;
kliknięcie nazwy tabeli rozwija listę jej kolumn wraz z typami. Pole _Zapytanie_ przyjmuje jedno
lub wiele poleceń SQL i wyróżnia kolorem słowa kluczowe, nazwy funkcji, teksty w apostrofach, liczby
i komentarze.

Po wpisaniu dwóch liter pod kursorem pojawia się lista podpowiedzi, czyli pasujących nazw tabel,
kolumn, funkcji i słów kluczowych. Pierwsza pozycja listy jest wyróżniona od razu. Klawisz Tab albo
kliknięcie wstawia wyróżnioną nazwę, klawisze strzałek w górę i w dół przesuwają wyróżnienie,
a klawisz Esc zamyka listę. Klawisz Enter kończy wiersz, a nazwę z listy wstawia tylko po
przesunięciu wyróżnienia strzałką. Gdy wpisane litery tworzą już pełne słowo, np. `desc`, lista się
nie pojawia; otwierają ją wtedy klawisze Ctrl+Spacja. Gdy lista nie jest widoczna, klawisz Tab
wstawia wcięcie.

Przycisk _Uruchom_ wykonuje zaznaczony fragment tekstu, a gdy nic nie jest zaznaczone, całą
zawartość pola. Każde polecenie jest wykonywane osobno i daje osobny wynik z liczbą wierszy. Gdy
poleceń jest kilka, nad każdym wynikiem konsola pokazuje treść polecenia. Dla polecenia z błędem
konsola wyświetla komunikat błędu, a pozostałe polecenia są wykonywane dalej. Wyjątkiem jest
niezamknięty apostrof. Konsola traktuje wtedy całą dalszą część pola jako tekst, więc kolejne
polecenia nie zostają wykonane. Wartość `NULL`, oznaczająca brak wartości (@roz-baza[część]), jest
wyróżniona szarą kursywą (na @rys-konsola[rysunku] w kolumnie `description`). Przycisk _Schemat
bazy_ rysuje diagram tabel i powiązań między nimi (@roz-baza[część]).

#zrzut("rys-konsola", "zrzuty/01_konsola.png", [Konsola SQL: panel _Tabele_, pole _Zapytanie_,
przyciski i wynik zapytania.], width: 95%)

Zawartość pola _Zapytanie_ i zmiany w bazie są zapamiętywane w przeglądarce i pozostają po odświeżeniu
strony. Dotyczy to jednej przeglądarki na jednym komputerze; pracę przenosi się na inny komputer
za pomocą pliku z rozwiązaniami. W oknie prywatnym (incognito) przeglądarka usuwa bazę i zawartość
pola po zamknięciu okna. Przycisk _Przywróć bazę początkową_ przywraca stan początkowy bazy,
czyli wczytuje skrypt `sklep.sql` od nowa. Pierwsze kliknięcie zmienia napis na przycisku na _Kliknij ponownie, aby usunąć
zmiany_, a drugie kliknięcie, wykonane w ciągu czterech sekund, odtwarza bazę. Zawartość pola
_Zapytanie_ pozostaje bez zmian. Przyciski _Zapisz do pliku
.sql_ i _Wczytaj plik .sql_ służą do zapisu i odczytu rozwiązań (@roz-oddanie[część]).

== Instalator PostgreSQL

Instalator dla systemu Windows jest dostępny na stronie
#link("https://www.postgresql.org/download/windows/")[postgresql.org/download/windows]. Odnośnik
_Download the installer_ prowadzi do instalatora przygotowanego przez firmę EDB; na stronie EDB
należy wybrać wersję 18. Instalację w systemach macOS i Linux opisuje strona
#link("https://www.postgresql.org/download/")[postgresql.org/download].

#krok[
  Pobierz instalator PostgreSQL w wersji 18 i uruchom go. W oknie _Select Components_ pozostaw
  zaznaczone składniki _PostgreSQL Server_, _pgAdmin 4_ i _Command Line Tools_. Ustaw hasło
  użytkownika `postgres` i zapamiętaj je. Nie zmieniaj pozostałych ustawień, w tym portu `5432`.
  Na ostatnim ekranie instalatora usuń zaznaczenie pola _Launch Stack Builder at exit_.
]

Użytkownik `postgres` jest administratorem serwera bazy danych. Port `5432` to numer, pod którym
serwer przyjmuje połączenia.

#pojecie("pgAdmin")[Program okienkowy do zarządzania serwerem PostgreSQL. Pokazuje bazy i tabele
w postaci drzewa, a w oknie _Query Tool_ pozwala wpisywać i wykonywać polecenia SQL.]

#krok[
  Uruchom program pgAdmin. W drzewie _Servers_ rozwiń serwer _PostgreSQL 18_ i podaj hasło użytkownika
  `postgres`. Kliknij prawym przyciskiem myszy gałąź _Databases_, wybierz _Create_, a następnie
  _Database..._, wpisz nazwę `sklep` i zapisz przyciskiem _Save_. Zaznacz nową bazę `sklep`
  i w menu _Tools_ wybierz _Query Tool_. Otwórz plik `sklep.sql` przyciskiem z ikoną folderu (_Open File_) na pasku narzędzi
  i wykonaj go klawiszem F5.
]

Skrypt `sklep.sql` usuwa tabele, jeśli istnieją, tworzy je od nowa i wstawia dane. Ponowne wykonanie
skryptu przywraca więc stan początkowy bazy. Zapytania z instrukcji wpisuje się w oknie _Query Tool_
otwartym dla bazy `sklep` (@rys-pgadmin[rys.]). Na rysunku po lewej widać drzewo z zaznaczoną bazą
`sklep`, u góry pole zapytania, a u dołu kartę _Data Output_ z wynikiem. Klawisz F5 wykonuje
zaznaczony fragment albo całą zawartość okna, a karta _Data Output_ pokazuje wynik ostatniego
zapytania.

#zrzut("rys-pgadmin", "zrzuty/02_pgadmin.png", [Okno _Query Tool_ programu pgAdmin z bazą `sklep`
i wynikiem zapytania w karcie _Data Output_.], width: 95%)

== Docker

#pojecie("Docker")[Narzędzie, które uruchamia programy w kontenerach, czyli odizolowanych
środowiskach z gotowym oprogramowaniem i potrzebnymi mu plikami systemowymi. Docker Compose uruchamia kontenery opisane
w pliku `docker-compose.yml`.]

Plik `docker-compose.yml` opisuje jeden kontener o nazwie `sklep-db`, uruchamiany z obrazu
`postgres:18-alpine`. Obraz to gotowy szablon kontenera z programami i plikami systemowymi. Przy pierwszym
uruchomieniu w kontenerze powstaje baza `sklep` z użytkownikiem `student` i hasłem `student`,
a następnie zostaje wykonany skrypt `sklep.sql`. Serwer przyjmuje połączenia na porcie `5432`.

#krok[
  W terminalu przejdź do katalogu `cwiczenia/baza` rozpakowanego repozytorium i wykonaj:

  ```
  docker compose up -d
  ```
]

Znaczenie części polecenia:

- `docker compose up` tworzy i uruchamia kontenery opisane w pliku `docker-compose.yml` z bieżącego
  katalogu,
- `-d` uruchamia kontener w tle, więc terminal pozostaje dostępny dla kolejnych poleceń.

Z bazą można połączyć się programem `psql` działającym w kontenerze (@roz-psql[część]) albo
dowolnym programem okienkowym, np. pgAdmin, podając adres `localhost`, port `5432` oraz użytkownika
i hasło `student`.
Stan początkowy przywraca ponowne wykonanie skryptu:

```
docker exec sklep-db psql -U student -d sklep -f /docker-entrypoint-initdb.d/sklep.sql
```

Znaczenie części polecenia:

- `docker exec sklep-db` wykonuje polecenie w działającym kontenerze `sklep-db`,
- `psql` to program kliencki PostgreSQL, opisany w @roz-psql[części],
- `-U student` podaje nazwę użytkownika bazy, a `-d sklep` nazwę bazy,
- `-f` wskazuje plik ze skryptem SQL; ścieżka dotyczy systemu plików kontenera, do którego plik
  `docker-compose.yml` podłącza `sklep.sql`.

Polecenie `docker compose stop` zatrzymuje kontener bez utraty danych. Polecenie
`docker compose down -v` usuwa kontener razem z danymi bazy, a kolejne `docker compose up -d`
tworzy bazę od nowa.

= Baza sklepu Mydło i Powidło <roz-baza>

Relacyjna baza danych przechowuje dane w tabelach. Tabela ma ustalony zestaw kolumn; każda kolumna
ma nazwę i typ, np. liczba całkowita, tekst albo data. Wiersz tabeli opisuje jeden obiekt, np. jeden
produkt albo jednego klienta, i ma w każdej kolumnie wartość albo `NULL`. Wartość `NULL` oznacza brak wartości:
informacja jest nieznana albo nie dotyczy wiersza. `NULL` nie jest liczbą zero ani pustym tekstem.

Klucz główny (_primary key_) to kolumna albo zestaw kolumn, których wartość jednoznacznie wskazuje
wiersz. Wartości klucza głównego nie mogą się powtarzać ani być `NULL`. W każdej tabeli
bazy sklepu poza `order_items` jest to kolumna `id`, numerowana automatycznie. Klucz obcy (_foreign
key_) to kolumna albo zestaw kolumn, które przechowują wartość klucza głównego innej tabeli i w ten
sposób łączą wiersze obu tabel. Na przykład kolumna `customer_id` w tabeli `orders` wskazuje klienta, który złożył
zamówienie. Baza nie pozwala wpisać do klucza obcego wartości, której nie ma w tabeli wskazywanej. Klucz obcy może
natomiast zawierać `NULL`, jeśli kolumna na to pozwala.

Powiązanie łączy wiersze dwóch tabel za pomocą klucza obcego. Schemat bazy, czyli opis jej tabel,
kolumn i powiązań, przedstawiono na @rys-schemat[rysunku]. Każde powiązanie przedstawia na nim linia
między tabelą z kluczem obcym a tabelą, do której ten klucz się odwołuje.

#let er(..a) = dnode(shape: fletcher.shapes.rect, ..a)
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

Zawartość tabel zestawiono poniżej. Nazwy tabel i kolumn są zapisane po angielsku, a dane po polsku.

#table(
  columns: (auto, 1fr),
  table.header[Tabela][Zawartość],
  [`categories`], [kategorie produktów: numer i nazwa],
  [`products`], [produkty: nazwa, kategoria, cena w złotych (`price`), liczba sztuk w magazynie
    (`stock`), opis],
  [`customers`], [klienci: imię, nazwisko, adres e-mail, miasto, data rejestracji (`registered_on`)],
  [`orders`], [zamówienia: klient, data złożenia (`ordered_on`), status (`nowe`, `wysłane`,
    `dostarczone` albo `anulowane`)],
  [`order_items`], [pozycje zamówień: zamówienie, produkt, liczba sztuk (`quantity`)],
)

#let symbol(m) = context if target() == "html" { html.frame(diagram(spacing: 13mm, dedge((0, 0), (1, 0), m))) } else { diagram(spacing: 13mm, dedge((0, 0), (1, 0), m)) }
// akapit i legenda razem, zeby zapowiedz nie zostala sama na koncu strony
#block(breakable: false)[
Na @rys-schemat[rysunku] zastosowano notację kurzej stopki (_crow's foot_), używaną w wielu programach
do projektowania baz danych. Symbol na końcu linii przy danej tabeli określa, ile wierszy tej tabeli
może odpowiadać jednemu wierszowi tabeli po drugiej stronie linii. Znaczenie symboli podano poniżej.
Każdy symbol narysowano tak, jakby opisywana tabela bazy znajdowała się po jego prawej stronie.

#table(
  columns: (auto, 1fr),
  align: horizon,
  table.header[Symbol][Liczba wierszy tabeli, przy której znajduje się symbol],
  symbol("-1!"), [dokładnie jeden (dwie kreski)],
  symbol("-1?"), [zero albo jeden (kółko z kreską)],
  symbol("-n?"), [zero, jeden albo wiele (rozwidlenie z kółkiem)],
)
]

Linia między tabelami `customers` i `orders` ma przy tabeli `orders` rozwidlenie z kółkiem, więc jeden
klient może mieć zero, jedno albo wiele zamówień. Przy tabeli `customers` znajdują się dwie kreski,
więc każde zamówienie należy do dokładnie jednego klienta. Kolumna `customer_id` przechowuje numer
jednego klienta, dlatego zamówienie wskazuje najwyżej jednego klienta. Kolumna ma też ograniczenie
`NOT NULL`, czyli regułę, która nie dopuszcza w niej wartości `NULL`. Z tego powodu nie można
zapisać zamówienia bez klienta. Kolumna `category_id` w tabeli `products` dopuszcza `NULL`, dlatego przy
tabeli `categories` znajduje się kółko z kreską. Oznacza to, że produkt należy do jednej kategorii
albo do żadnej.

Powiązania tabel dzieli się na trzy typy. W powiązaniu jeden do jednego (1:1) jednemu wierszowi
każdej z tabel odpowiada najwyżej jeden wiersz drugiej tabeli. Przykładem jest powiązanie pracownika
z przydzieloną mu kartą dostępu. Na schemacie żaden koniec takiej linii nie ma rozwidlenia.
W powiązaniu jeden do wielu (1:N) jednemu wierszowi pierwszej tabeli może odpowiadać wiele wierszy
drugiej tabeli, a jednemu wierszowi drugiej tabeli najwyżej jeden wiersz pierwszej. Rozwidlenie
znajduje się wtedy na jednym końcu linii, przy tabeli z kluczem obcym. Wszystkie linie na
@rys-schemat[rysunku] przedstawiają powiązania jeden do wielu. W powiązaniu wiele do wielu (N:M)
jednemu wierszowi każdej z tabel może odpowiadać wiele wierszy drugiej tabeli. Litery N i M
oznaczają w tych zapisach dowolną liczbę wierszy.

Zamówienia i produkty łączy powiązanie wiele do wielu, ponieważ jedno zamówienie zawiera wiele
produktów, a jeden produkt występuje w wielu zamówieniach. Na @rys-schemat[rysunku] nie ma jednak
takiej linii. Kolumna klucza obcego przechowuje w jednym wierszu tylko jedną wartość, dlatego wiersz
tabeli `orders` nie może wskazać wszystkich produktów zamówienia. Takie powiązanie baza zapisuje
w osobnej tabeli `order_items`, nazywanej tabelą łączącą (_junction table_). Ma ona dwa powiązania jeden do wielu,
z tabelą `orders` i z tabelą `products`. Każdy wiersz tej tabeli to jedna pozycja zamówienia. Klucz
główny tabeli `order_items` składa się z dwóch kolumn, `order_id` i `product_id`, więc ten sam
produkt może wystąpić w danym zamówieniu tylko raz.

Zapytania w tej instrukcji odczytują dane z jednej tabeli. Schemat pozwala ustalić, co opisuje jeden
wiersz tabeli i do której tabeli prowadzi wartość klucza obcego. Na przykład liczba w kolumnie
`product_id` tabeli `order_items` jest numerem produktu z tabeli `products`. Zapytania, które łączą
wiersze kilku tabel, są tematem kolejnego ćwiczenia.

Ten sam schemat, w innym układzie tabel, rysuje konsola SQL na podstawie aktualnej struktury bazy,
czyli jej tabel i kluczy. Diagram pokaże więc także tabele dodane w kolejnym ćwiczeniu.

#krok[
  W konsoli kliknij przycisk _Schemat bazy_, a następnie najedź kursorem myszy na tabelę `orders`
  na diagramie.
]

Pod przyciskami pojawia się diagram tabel z oznaczeniem kluczy (PK, FK), typami kolumn i liniami
powiązań w tej samej notacji. Każda linia zaczyna się przy kolumnie klucza obcego i kończy przy
kolumnie klucza głównego tabeli wskazywanej. Po najechaniu na tabelę `orders` wyróżnione zostają jej
dwa powiązania i połączone nimi tabele, a pozostałe tabele zostają wyszarzone
(@rys-schemat-konsola[rys.]). Linia do tabeli `order_items` pokazuje, że jedno zamówienie może mieć
zero, jedną albo wiele pozycji. Kliknięcie przycisku _Uruchom_ zastępuje diagram wynikiem zapytania.

#zrzut("rys-schemat-konsola", "zrzuty/03_schemat.png", [Diagram wyświetlany przyciskiem _Schemat
bazy_ w konsoli SQL, z wyróżnionymi powiązaniami tabeli `orders`.])

#krok[
  W panelu _Tabele_ konsoli kliknij nazwę tabeli `orders` i odczytaj typ kolumny `ordered_on`.
]

Kolumna `ordered_on` ma typ `date`. Panel _Tabele_ pokazuje sam typ, bez długości tekstu i liczby
cyfr; pełny typ, np. `numeric(10,2)`, pokazuje polecenie `\d` programu `psql` (@roz-psql[część]). W programie pgAdmin kolumny tabeli pokazuje drzewo bazy
po rozwinięciu kolejno gałęzi _Schemas_, _public_ i _Tables_. Typy kolumn używane w bazie sklepu
to `integer` (liczba całkowita), `character varying` (tekst
o ograniczonej długości, skrótowo zapisywany `varchar`), `text` (tekst bez ograniczenia długości),
`numeric` (dokładna liczba dziesiętna, używana dla kwot; kolumna `price` ma typ `numeric(10,2)`,
czyli do dziesięciu cyfr, w tym dwie po przecinku) i `date` (data).

#upel-test("Test 1: schemat bazy sklepu", [tej części], 495612)

= Plik z rozwiązaniami <roz-oddanie>

Rozwiązania wszystkich zadań zapisuje się w jednym pliku tekstowym z rozszerzeniem `.sql`. Przed
każdym rozwiązaniem znajduje się znacznik w osobnej linii: `-- zadanie N`, a dla zadania
z gwiazdką `-- zadanie N*`. Dwa znaki `-` rozpoczynają w SQL komentarz, czyli tekst pomijany przez bazę danych.

```sql
-- zadanie 1
SELECT ...;

-- zadanie 9*
SELECT ...;
```

#krok[
  Usuń zawartość pola _Zapytanie_ i wpisz w pierwszej linii znacznik `-- zadanie 1`. Rozwiązania
  kolejnych zadań dopisuj pod poprzednimi, każde poprzedzone swoim znacznikiem.
]

Plik jest sprawdzany przez skrypt, który wykonuje każde zapytanie na bazie w stanie początkowym i porównuje jego
wynik z wynikiem wzorcowym. Z tego powodu:

- pod znacznikiem znajduje się dokładnie jedno zapytanie zakończone średnikiem,
- kolumny wyniku występują w kolejności podanej w treści zadania; nazwy nowych kolumn podane
  w treści (np. `full_name`) nadaje się słowem `AS` (@roz-select[część]), a kolumny tabeli zachowują
  swoje nazwy,
- kolejność wierszy ma znaczenie tylko w zadaniach, które wymagają sortowania,
- plik zawiera wyłącznie rozwiązania zadań,
- zadania bez rozwiązania pomija się razem ze znacznikiem.

Przykład z ramki KROK wpisuje się na końcu pola, wykonuje po zaznaczeniu i usuwa. Tak samo postępuje
się z zapytaniami pomocniczymi wymaganymi przez polecenia „Sprawdź” i „Porównaj” w treści
niektórych zadań. Wyniki tych sprawdzeń nie są oceniane i nie zapisuje się ich w pliku.

Aby sprawdzić pojedyncze rozwiązanie, należy je zaznaczyć i nacisnąć klawisze Ctrl+Enter. Przycisk
_Uruchom_ bez zaznaczenia wykonuje wszystkie polecenia z pola po kolei, a nad każdym wynikiem
konsola pokazuje treść polecenia razem ze znacznikiem (@roz-srodowisko[część]). Typowe komunikaty
błędów i sposób ich poprawy zestawiono w @roz-podsumowanie[części]. W programie pgAdmin karta
_Data Output_ pokazuje wynik tylko ostatniego zapytania, dlatego każde rozwiązanie sprawdza się
osobno, po zaznaczeniu, klawiszem F5.

Przed oddaniem pliku należy usunąć z pola wszystko poza znacznikami i rozwiązaniami, a następnie
kliknąć przycisk _Uruchom_ bez zaznaczenia. Liczba wyników powinna być równa liczbie znaczników, a żadne
polecenie nie powinno kończyć się błędem.

W konsoli SQL przycisk _Zapisz do pliku .sql_ zapisuje zawartość pola _Zapytanie_ do pliku
`rozwiazania.sql` w katalogu pobranych plików przeglądarki (zwykle _Pobrane_), a przycisk _Wczytaj
plik .sql_ wczytuje plik do pola. W programie pgAdmin zawartość okna _Query Tool_ zapisuje się do
pliku przyciskiem _Save File_ albo klawiszami Ctrl+S. Przy pracy w terminalu rozwiązania zapisuje
się w dowolnym edytorze tekstu. Rozwiązania oddaje się w kursie UPEL, w zadaniu _Zadania SQL -
spotkanie 1_, które podaje też termin oddania. Zawartość pola _Zapytanie_ można wkleić do pola
tekstowego zadania albo przesłać plik `rozwiazania.sql`. Ocena zależy od liczby poprawnie
rozwiązanych zadań.

= Pierwsze zapytania <roz-select>

Polecenie `SELECT` odczytuje dane z bazy, jest więc zapytaniem. Po słowie `SELECT`
podaje się kolumny wyniku, a po słowie `FROM` tabelę, z której pochodzą wiersze. Średnik kończy
polecenie.

#krok[
  Wykonaj zapytanie, które odczytuje wszystkie kolumny i wszystkie wiersze tabeli `products`:

  ```sql
  SELECT * FROM products;
  ```
]

Znak `*` oznacza wszystkie kolumny tabeli. Wynik ma 30 wierszy, po jednym dla każdego produktu.
Pierwszy wiersz to `1 | Słuchawki bezprzewodowe | 1 | 249.99 | 14 | Słuchawki nauszne z redukcją szumów`. W kolumnie `description` niektórych produktów występuje `NULL`, co oznacza, że produkt nie ma
opisu.

Słowa kluczowe SQL (`SELECT`, `FROM`) można pisać małymi lub wielkimi literami. W instrukcji są
zapisane wielkimi literami, żeby odróżniały się od nazw tabel i kolumn.

#krok[
  Wykonaj zapytanie, które odczytuje tylko nazwę i cenę produktów:

  ```sql
  SELECT name, price FROM products;
  ```
]

Wynik ma nadal 30 wierszy, ale tylko dwie kolumny, w kolejności podanej po słowie `SELECT`. Nazwy
kolumn oddziela się przecinkami.

#krok[
  Wykonaj kolejno dwa zapytania z błędami. W wyniku drugiego porównaj nagłówek kolumny z jej
  zawartością:

  ```sql
  SELECT * FROM produkty;
  SELECT name price FROM products LIMIT 3;
  ```
]

Pierwsze zapytanie kończy się komunikatem `relation "produkty" does not exist`. W komunikatach
PostgreSQL słowo _relation_ oznacza tabelę, więc komunikat informuje, że tabela `produkty` nie
istnieje. Nazwy tabel i kolumn należy sprawdzać w panelu _Tabele_. Typowe komunikaty błędów
zestawiono w @roz-podsumowanie[części].

Przy drugim zapytaniu baza nie zgłasza błędu, choć brakuje w nim przecinka. Wynik ma trzy wiersze i jedną
kolumnę o nagłówku `price`, która zawiera nazwy produktów. Słowo zapisane bezpośrednio po kolumnie
staje się jej aliasem, czyli nazwą kolumny w wyniku. Fragment `LIMIT 3` ogranicza wynik do trzech
wierszy; dokładniej opisuje go @roz-order[część].

#zadanie("1")[Wypisz imię, nazwisko i miasto wszystkich klientów (kolumny `first_name`, `last_name`,
`city`).][25 wierszy, pierwszy `Anna | Kowalczyk | Kraków`.]

Kolumna wyniku może być wyrażeniem obliczanym dla każdego wiersza. Słowo `AS` nadaje takiej kolumnie
nazwę.

#krok[
  Oblicz wartość towaru w magazynie dla każdego produktu, czyli cenę pomnożoną przez liczbę sztuk:

  ```sql
  SELECT name, price, stock, price * stock AS stock_value FROM products;
  ```
]

Wynik ma 30 wierszy i cztery kolumny. Ostatnia nazywa się `stock_value`; w pierwszym wierszu ma
wartość `3499.86`, czyli iloczyn ceny 249,99 zł i liczby 14 sztuk. Wyrażenie tworzy kolumnę wyniku, a dane w tabeli
pozostają bez zmian. W wyrażeniach można używać operatorów `+`, `-`, `*` i `/`.

#zadanie("2")[Wypisz dla każdego klienta imię i nazwisko oddzielone spacją, w jednej kolumnie
o nazwie `full_name`, oraz adres e-mail (kolumna `email`). Operator `||` łączy teksty. Tekst wpisany w zapytaniu ujmuje się w apostrofy, więc spację zapisuje
się jako `' '`. Na przykład wyrażenie `'Jan' || ' ' || 'Nowak'` daje tekst `Jan Nowak`.][25 wierszy, pierwszy `Anna Kowalczyk | anna.kowalczyk@example.com`.]

= Filtrowanie wierszy: WHERE <roz-where>

Klauzula `WHERE` (część zapytania zaczynająca się od tego słowa) zostawia w wyniku tylko te wiersze,
dla których podany warunek jest prawdziwy. Zapisuje się ją po `FROM`.

== Porównania

#krok[
  Wypisz produkty droższe niż 500 zł:

  ```sql
  SELECT name, price FROM products WHERE price > 500;
  ```
]

Wynik ma dwa wiersze: `Monitor 27 cali | 1299.00` i `Rower stacjonarny | 1499.00`. Operatory
porównania zestawiono w tabeli poniżej.

#table(
  columns: (auto, 1fr),
  table.header[Operator][Znaczenie],
  [`=`], [równe],
  [`<>`], [różne],
  [`<`, `<=`], [mniejsze, mniejsze lub równe],
  [`>`, `>=`], [większe, większe lub równe],
)

#krok[
  Wypisz klientów z Krakowa. Wykonaj kolejno obie wersje:

  ```sql
  SELECT first_name, last_name FROM customers WHERE city = Kraków;
  SELECT first_name, last_name FROM customers WHERE city = 'Kraków';
  ```
]

Pierwsza wersja kończy się komunikatem `column "kraków" does not exist`. Słowo bez apostrofów baza
traktuje jako nazwę kolumny, a nazwę zapisaną bez cudzysłowu zamienia na małe litery. Druga wersja
zwraca sześć wierszy. Tekst i daty zapisuje się w SQL w apostrofach, np. `'Kraków'`, `'2026-01-01'`.
Cudzysłów (`"`) służy w SQL do zapisu nazw tabel i kolumn.

Porównanie tekstu rozróżnia wielkie i małe litery oraz polskie znaki. Warunek
`city = 'krakow'` nie powoduje błędu, ale zwraca zero wierszy. Dotyczy to także statusów zamówień,
zapisanych małymi literami. Daty porównuje się tymi samymi operatorami co liczby; data wcześniejsza
jest mniejsza od późniejszej.

#zadanie("3")[Wypisz nazwę i liczbę sztuk w magazynie (`name`, `stock`) produktów, których nie ma
w magazynie.][3 wiersze, pierwszy `Powerbank 20000 mAh | 0`.]

== Łączenie warunków: AND i OR

#krok[
  Wypisz książki (kategoria 2) tańsze niż 80 zł:

  ```sql
  SELECT name, category_id, price FROM products WHERE category_id = 2 AND price < 80;
  ```
]

Operator `AND` wymaga spełnienia obu warunków. Wynik ma trzy wiersze, pierwszy `Podstawy SQL | 2 | 59.00`. Operator `OR` wymaga spełnienia co najmniej jednego warunku, a `NOT` odwraca warunek.

#krok[
  Wypisz produkty z kategorii 1 lub 4 tańsze niż 100 zł. Wykonaj obie wersje i sprawdź, czy
  w wyniku pierwszej wszystkie produkty kosztują mniej niż 100 zł:

  ```sql
  SELECT name, category_id, price FROM products
  WHERE category_id = 1 OR category_id = 4 AND price < 100;
  SELECT name, category_id, price FROM products
  WHERE (category_id = 1 OR category_id = 4) AND price < 100;
  ```
]

Pierwsza wersja zwraca 11 wierszy, w tym `Monitor 27 cali | 1 | 1299.00`, choć miały to być produkty
tańsze niż 100 zł. Druga zwraca pięć wierszy, wszystkie tańsze niż 100 zł. Operator `AND` ma wyższy
priorytet niż `OR`, czyli jest stosowany wcześniej, podobnie jak mnożenie przed dodawaniem. Pierwsza wersja oznacza więc „kategoria 1 albo
(kategoria 4 i cena poniżej 100 zł)”. Nawiasy w drugiej wersji ustalają zamierzoną kolejność.
Warunki z `AND` i `OR` w jednym zapytaniu należy zawsze ujmować w nawiasy.

Polecenie SQL może zajmować kilka linii; koniec polecenia wyznacza średnik.

#zadanie("4")[Wypisz numer zamówienia, numer klienta i datę (`id`, `customer_id`, `ordered_on`)
zamówień o statusie `nowe` złożonych 1 stycznia 2026 roku lub później.][3 wiersze, pierwszy `21 | 19 | 2026-02-16`.]

== Lista i zakres wartości: IN i BETWEEN

#krok[
  Wypisz zamówienia, które jeszcze nie dotarły do klienta, oraz produkty w cenie od 100 do 200 zł:

  ```sql
  SELECT id, ordered_on, status FROM orders WHERE status IN ('nowe', 'wysłane');
  SELECT name, price FROM products WHERE price BETWEEN 100 AND 200;
  ```
]

Warunek `status IN ('nowe', 'wysłane')` jest prawdziwy, gdy wartość należy do listy w nawiasie.
Zastępuje on zapis `status = 'nowe' OR status = 'wysłane'`. Pierwsze zapytanie zwraca 22 wiersze,
pierwszy `1 | 2025-01-26 | nowe`.

Warunek `BETWEEN 100 AND 200` obejmuje oba końce zakresu, więc oznacza `price >= 100 AND price <= 200`.
Drugie zapytanie zwraca dziesięć wierszy, wśród nich `Karta podarunkowa 100 zł | 100.00`, która leży
dokładnie na granicy. `BETWEEN` działa tak samo dla dat, np. `ordered_on BETWEEN '2026-05-01' AND '2026-05-31'`.

#zadanie("5")[Wypisz imię, nazwisko i miasto (`first_name`, `last_name`, `city`) klientów z Gdańska lub
Poznania. Użyj operatora `IN`.][5 wierszy, pierwszy `Magdalena | Kamińska | Gdańsk`.]

#zadanie("6")[Wypisz numer, numer klienta, datę i status (`id`, `customer_id`, `ordered_on`,
`status`) zamówień z pierwszego kwartału 2026 roku, czyli od 1 stycznia do 31 marca
włącznie.][6 wierszy, pierwszy `17 | 1 | 2026-01-13 | dostarczone`.]

== Wzorce tekstu: LIKE

#krok[
  Wypisz produkty, których nazwa zaczyna się od litery K, oraz produkty z ciągiem znaków „led”
  w nazwie:

  ```sql
  SELECT name FROM products WHERE name LIKE 'K%';
  SELECT name FROM products WHERE name ILIKE '%led%';
  ```
]

Operator `LIKE` porównuje tekst ze wzorcem. Znak `%` we wzorcu oznacza dowolny ciąg znaków, także
pusty, a znak `_` dokładnie jeden dowolny znak. Pierwsze zapytanie zwraca siedem wierszy, pierwszy
`Klawiatura mechaniczna`. `LIKE` rozróżnia wielkie i małe litery. Operator `ILIKE` nie należy do
standardu SQL (jest rozszerzeniem PostgreSQL) i nie rozróżnia wielkości liter, dlatego drugie zapytanie zwraca jeden
wiersz, `Lampka biurkowa LED`.

#zadanie("7")[Wypisz imię i nazwisko (`first_name`, `last_name`) klientów, których nazwisko kończy się
na „ska”.][7 wierszy,
pierwszy `Katarzyna | Wiśniewska`.]

== Brak wartości: IS NULL

#krok[
  Wypisz klientów, którzy nie podali miasta. Wykonaj obie wersje:

  ```sql
  SELECT first_name, last_name FROM customers WHERE city = NULL;
  SELECT first_name, last_name FROM customers WHERE city IS NULL;
  ```
]

Przy pierwszej wersji baza nie zgłasza błędu, ale wynik ma zero wierszy. Druga zwraca trzy wiersze: `Ewa | Woźniak`, `Łukasz | Piotrowski` i `Wojciech | Jabłoński`. `NULL` oznacza wartość nieznaną, więc
porównanie z nim operatorem `=` lub `<>` daje wynik nieznany, który nie jest ani prawdą, ani
fałszem.
`WHERE` zostawia wyłącznie wiersze, dla których warunek jest prawdziwy. Brak wartości sprawdza się
operatorem `IS NULL`, a jej obecność operatorem `IS NOT NULL`.

#zadanie("8")[Wypisz nazwy (kolumna `name`) produktów, które nie mają opisu.][16 wierszy, pierwszy `Mysz optyczna`.]

#zadanie("9*")[Wypisz imię, nazwisko i miasto (`first_name`, `last_name`, `city`) klientów spoza Krakowa, łącznie z klientami, którzy
nie podali miasta. Porównaj liczbę wierszy z wynikiem samego warunku `city <> 'Kraków'`.][19 wierszy,
pierwszy `Piotr | Nowak | Warszawa`.]

= Sortowanie, LIMIT i DISTINCT <roz-order>

Bez klauzuli `ORDER BY` kolejność wierszy wyniku nie jest określona. Zwykle odpowiada kolejności
wstawiania danych, ale baza tego nie gwarantuje.

#krok[
  Posortuj produkty od najdroższego, a klientów według miasta i nazwiska:

  ```sql
  SELECT name, price FROM products ORDER BY price DESC;
  SELECT first_name, last_name, city FROM customers ORDER BY city, last_name;
  ```
]

`ORDER BY` sortuje rosnąco, a słowo `DESC` po kolumnie zmienia kierunek na malejący. Pierwsze
zapytanie zaczyna się od `Rower stacjonarny | 1499.00`. Produkty `Piłka do siatkówki` i `Algorytmy w praktyce` mają tę samą cenę 119,00 zł, więc ich wzajemna kolejność nie jest określona. Jednoznaczną
kolejność daje dopiero druga kolumna sortowania.

Słowo `DESC` dotyczy tylko kolumny zapisanej bezpośrednio przed nim. `ORDER BY price DESC, name` sortuje według ceny
malejąco, a produkty o tej samej cenie według nazwy rosnąco. W `ORDER BY` można też podać alias
kolumny wyniku, np. `ORDER BY stock_value DESC`.

Drugie zapytanie sortuje według miasta, a klientów z tego samego miasta według nazwiska. Zaczyna się
od `Magdalena | Kamińska | Gdańsk`. Klienci bez miasta znajdują się na końcu, bo PostgreSQL przy
sortowaniu rosnącym umieszcza `NULL` za wszystkimi innymi wartościami.

#zadanie("10")[Wypisz nazwę, numer kategorii i cenę wszystkich produktów (`name`, `category_id`,
`price`). Posortuj wynik według numeru kategorii, a w obrębie kategorii od najtańszego produktu.][30 wierszy, pierwszy `Kabel USB-C 2 m | 1 | 29.99`,
ostatni `Karta podarunkowa 100 zł | NULL | 100.00`.]

#krok[
  Wypisz pięć najdroższych produktów:

  ```sql
  SELECT name, price FROM products ORDER BY price DESC LIMIT 5;
  ```
]

`LIMIT 5` zostawia pięć pierwszych wierszy wyniku. Stosuje się go razem z `ORDER BY`, bo bez sortowania kolejność
wierszy nie jest określona. Wynik zaczyna się od `Rower stacjonarny | 1499.00` i kończy się na
`Klocki konstrukcyjne 500 el. | 199.99`.

#zadanie("11")[Wypisz imię, nazwisko i datę rejestracji (`first_name`, `last_name`,
`registered_on`) trzech klientów, którzy zarejestrowali się najwcześniej, w kolejności od
najwcześniejszej daty rejestracji.][3 wiersze, pierwszy `Ewa | Woźniak | 2023-04-16`.]

#zadanie("12*")[Wypisz nazwę i cenę (`name`, `price`) produktów z miejsc od 6. do 10. na liście
posortowanej od najdroższego, w tej samej kolejności. Fragment `OFFSET n`, zapisany po `LIMIT`, pomija `n` pierwszych wierszy wyniku.][5 wierszy,
pierwszy `Głośnik Bluetooth | 199.00`.]

#krok[
  Wypisz miasta klientów bez powtórzeń:

  ```sql
  SELECT DISTINCT city FROM customers ORDER BY city;
  ```
]

`DISTINCT` usuwa z wyniku powtarzające się wiersze. Wynik ma osiem wierszy: siedem miast i jeden wiersz z `NULL`.
`DISTINCT`, inaczej niż operator `=`, uznaje wszystkie wartości `NULL` za jednakowe.

#zadanie("13")[Wypisz różne statusy zamówień (kolumna `status`) w kolejności alfabetycznej.][4 wiersze, pierwszy
`anulowane`.]

#upel-test("Test 2: wybieranie i sortowanie wierszy", [części 3–5], 495613)

= Funkcje agregujące <roz-agregacja>

Funkcja agregująca oblicza jedną wartość z wielu wierszy, np. ich liczbę albo sumę. Zapytanie
z funkcją agregującą bez grupowania zwraca jeden wiersz.

#krok[
  Policz klientów na trzy sposoby:

  ```sql
  SELECT count(*) AS all_customers, count(city) AS with_city,
         count(DISTINCT city) AS cities
  FROM customers;
  ```
]

Wynik to jeden wiersz `25 | 22 | 7`. Funkcja `count(*)` liczy wszystkie wiersze, `count(city)` liczy wiersze, w których
kolumna `city` nie jest `NULL`, a `count(DISTINCT city)` liczy różne wartości tej kolumny z pominięciem
`NULL`.

#krok[
  Oblicz najniższą, najwyższą i średnią cenę produktu oraz łączną liczbę sztuk w magazynie:

  ```sql
  SELECT min(price) AS min_price, max(price) AS max_price,
         round(avg(price), 2) AS avg_price, sum(stock) AS total_stock
  FROM products;
  ```
]

Wynik to `19.90 | 1499.00 | 194.25 | 1109`. Funkcje `min`, `max`, `avg` (średnia) i `sum` pomijają
wartości `NULL`. Funkcja `round(x, 2)` zaokrągla liczbę `x` do dwóch miejsc po przecinku. Funkcje
`min` i `max` działają także na datach i tekście. Argumentem funkcji agregującej może być wyrażenie
obliczane dla każdego wiersza, takie jak w @roz-select[części].

Funkcję agregującą można połączyć z klauzulą `WHERE`. Wtedy `WHERE` najpierw wybiera wiersze,
a funkcja agregująca obejmuje tylko wybrane wiersze.

#zadanie("14")[W jednym zapytaniu policz wszystkie produkty (kolumna `all_products`) i produkty, które
mają opis (kolumna `with_description`).][1 wiersz: `30 | 14`.]

#zadanie("15")[Dla książek (kategoria 2) oblicz liczbę produktów, średnią cenę zaokrągloną
funkcją `round` do dwóch miejsc po przecinku i łączną liczbę sztuk w magazynie
(kolumny `books`, `avg_price`, `total_stock`).][1 wiersz: `6 | 80.15 | 81`.]

= Grupowanie: GROUP BY i HAVING <roz-grupy>

== Grupy wierszy

Klauzula `GROUP BY` dzieli wiersze na grupy o tej samej wartości wskazanej kolumny. Funkcja
agregująca jest wtedy obliczana osobno dla każdej grupy, a wynik ma jeden wiersz na grupę.

#krok[
  Policz produkty w każdej kategorii, a następnie porównaj wynik z zawartością tabeli
  `categories` (`SELECT * FROM categories;`):

  ```sql
  SELECT category_id, count(*) AS product_count
  FROM products
  GROUP BY category_id
  ORDER BY category_id;
  ```
]

Wynik ma sześć wierszy: kategorie od `1 | 8` do `5 | 4` oraz ostatni wiersz `NULL | 1`. Produkty bez kategorii tworzą
osobną grupę. Tabela `categories` zawiera sześć kategorii, a w wyniku brakuje kategorii 6. Grupy
powstają wyłącznie z wierszy tabeli `products`, a do kategorii 6 nie należy żaden produkt. Wynik można też posortować według liczby produktów, pisząc `ORDER BY product_count DESC`.

Grupowanie na przykładzie kategorii 3 i 5 pokazano na @rys-grupowanie[rysunku]. Pięć wierszy
kategorii 3 tworzy jedną grupę, z której powstaje wiersz wyniku `3 | 5`, a cztery wiersze kategorii 5
dają wiersz `5 | 4`. Kolorem tła oznaczono wiersze należące do tej samej grupy.

#rysunek("rys-grupowanie", grid(
  columns: (auto, auto, auto), column-gutter: 8mm, align: horizon,
  table(
    columns: 2,
    fill: (_, y) => if y == 0 { accent-light } else if y <= 5 { rgb("#d3e2f4") } else { rgb("#e4d8f4") },
    table.header[`name`][`category_id`],
    [Lampka biurkowa LED], [3], [Kubek termiczny], [3], [Zestaw doniczek], [3],
    [Czajnik elektryczny], [3], [Konewka 10 l], [3],
    [Klocki konstrukcyjne 500 el.], [5], [Puzzle 1000 el.], [5], [Gra planszowa Kolej], [5],
    [Pluszowy miś], [5],
  ),
  text(font: sans-head, size: 9pt, fill: muted)[`GROUP BY category_id` \ `count(*)`],
  table(
    columns: 2,
    fill: (_, y) => if y == 0 { accent-light } else if y == 1 { rgb("#d3e2f4") } else { rgb("#e4d8f4") },
    table.header[`category_id`][`product_count`],
    [3], [5], [5], [4],
  ),
), [Grupowanie wierszy tabeli `products` według kategorii, na przykładzie kategorii 3 i 5. Każda
grupa daje jeden wiersz wyniku.])

#krok[
  Wykonaj zapytanie, które dodaje do wyniku nazwę produktu:

  ```sql
  SELECT category_id, name, count(*) FROM products GROUP BY category_id;
  ```
]

Zapytanie kończy się komunikatem:

```
column "products.name" must appear in the GROUP BY clause or be used in an aggregate function
```

Grupa kategorii 1 zawiera osiem produktów, a wiersz wyniku może pokazać
tylko jedną nazwę. W zapytaniu z `GROUP BY` po `SELECT` mogą więc wystąpić wyłącznie kolumny i wyrażenia,
według których grupuje się wiersze, oraz funkcje agregujące.

#zadanie("16")[Policz zamówienia w każdym statusie (kolumny `status`, `order_count`). Posortuj wynik
malejąco według liczby zamówień.][4 wiersze, pierwszy `dostarczone | 17`.]

== Warunek na grupach: HAVING

#krok[
  Wypisz kategorie, które mają co najmniej sześć produktów:

  ```sql
  SELECT category_id, count(*) AS product_count
  FROM products
  GROUP BY category_id
  HAVING count(*) >= 6
  ORDER BY category_id;
  ```
]

Wynik ma trzy wiersze: `1 | 8`, `2 | 6` i `4 | 6`. Klauzula `HAVING` zostawia te grupy, dla
których warunek jest prawdziwy. Działa podobnie jak `WHERE`, ale na grupach, dlatego może zawierać
funkcje agregujące.

#krok[
  Policz w każdej kategorii produkty droższe niż 100 zł i pozostaw kategorie, w których są co
  najmniej dwa takie produkty:

  ```sql
  SELECT category_id, count(*) AS product_count
  FROM products
  WHERE price > 100
  GROUP BY category_id
  HAVING count(*) >= 2
  ORDER BY product_count DESC;
  ```
]

Wynik ma trzy wiersze: `1 | 6`, `4 | 3` i `5 | 2`. `WHERE` odrzuca pojedyncze wiersze przed
grupowaniem, więc grupy zawierają tylko produkty droższe niż 100 zł. `HAVING` odrzuca całe grupy po
policzeniu. Funkcji agregującej nie można użyć w `WHERE`, ponieważ w chwili przetwarzania `WHERE` grupy
jeszcze nie istnieją. Zapytanie z warunkiem `count(*) >= 6` w `WHERE` kończy się komunikatem
`aggregate functions are not allowed in WHERE`.

== Logiczna kolejność przetwarzania zapytania

#krok[
  Wypisz produkty, których wartość w magazynie przekracza 3000 zł. Wykonaj obie wersje:

  ```sql
  SELECT name, price * stock AS stock_value FROM products
  WHERE stock_value > 3000;
  SELECT name, price * stock AS stock_value FROM products
  WHERE price * stock > 3000 ORDER BY stock_value DESC;
  ```
]

Pierwsza wersja kończy się komunikatem `column "stock_value" does not exist`. Druga zwraca cztery
wiersze, zaczynając od `Karta podarunkowa 100 zł | 50000.00`. Przyczyną jest logiczna kolejność przetwarzania
części zapytania (@rys-kolejnosc[rys.]), która różni się od kolejności zapisu i określa, które nazwy
są dostępne w danej części. Baza może fizycznie wykonać zapytanie inaczej, ale wynik zawsze
odpowiada tej kolejności. `WHERE` jest
przetwarzane przed `SELECT`, więc alias `stock_value` jeszcze wtedy nie istnieje. `ORDER BY` jest
przetwarzane po `SELECT`, dlatego aliasu można w nim użyć.

#rysunek("rys-kolejnosc", diagram(
  spacing: (3mm, 1mm),
  ..("FROM", "WHERE", "GROUP BY", "HAVING", "SELECT", "DISTINCT", "ORDER BY", "LIMIT").enumerate().map(((i, s)) =>
    dnode((i, 0), text(font: mono, size: 8pt, s), inset: 6pt)),
  ..range(7).map(i => dedge((i, 0), (i + 1, 0), "-|>")),
  node((0, 1), dtag[wybiera \ tabelę]), node((1, 1), dtag[odrzuca \ wiersze]),
  node((2, 1), dtag[tworzy \ grupy]), node((3, 1), dtag[odrzuca \ grupy]),
  node((4, 1), dtag[oblicza \ kolumny]), node((5, 1), dtag[usuwa \ powtórzenia]),
  node((6, 1), dtag[sortuje]), node((7, 1), dtag[ogranicza \ wiersze]),
), [Logiczna kolejność przetwarzania części zapytania. Pod każdą częścią podano jej działanie.])

`HAVING` także jest przetwarzane przed `SELECT`, dlatego warunek na grupach powtarza funkcję
agregującą (`HAVING count(*) >= 6`) zamiast odwoływać się do aliasu.

#zadanie("17")[Wypisz miasta, w których mieszka co najmniej trzech klientów (kolumny `city`,
`customer_count`), z pominięciem klientów bez miasta. Posortuj malejąco według liczby klientów, a przy
równej liczbie alfabetycznie według miasta.][4 wiersze, pierwszy `Kraków | 6`, ostatni
`Wrocław | 3`.]

#upel-test("Test 3: agregacja i grupowanie", [części 6–7], 495614)

= Zadania końcowe <roz-zadania>

Zadania z tej części łączą elementy zapytań z całej instrukcji. Zadania 18 i 20 korzystają
z tabeli `order_items` (@rys-schemat[rys.]).

Zadania 21 i 22 grupują wiersze według części daty. Funkcja `EXTRACT` zwraca wybraną część daty,
np. `EXTRACT(YEAR FROM registered_on)` zwraca rok z kolumny `registered_on`, a
`EXTRACT(MONTH FROM ...)` numer miesiąca. Grupować można także według wyrażenia. Zapis przenośny,
czyli działający w różnych systemach baz danych, powtarza w `GROUP BY` wyrażenie z `SELECT`, np.
`GROUP BY EXTRACT(YEAR FROM registered_on)`.

#uwaga[PostgreSQL pozwala zamiast wyrażenia podać w `GROUP BY` alias kolumny wyniku, np. alias
`year` nadany wyrażeniu `EXTRACT(YEAR FROM registered_on) AS year`. Standard SQL tego nie przewiduje,
a inne systemy baz danych mogą takiego zapisu nie przyjąć. W `WHERE` i `HAVING` alias nie działa.]

#zadanie("18")[Dla każdego zamówienia oblicz łączną liczbę zamówionych sztuk (kolumny `order_id`,
`items`). Pozostaw zamówienia, które mają co najmniej siedem sztuk. Posortuj malejąco według liczby
sztuk, a przy równej liczbie rosnąco według numeru zamówienia.][8 wierszy, pierwszy `15 | 9`, drugi `17 | 9`,
ostatni `26 | 7`.]

#zadanie("19")[Oblicz wartość towaru w magazynie (cena pomnożona przez liczbę sztuk) w każdej
kategorii (kolumny `category_id`, `stock_value`). Posortuj malejąco według wartości. Sprawdź, który
produkt tworzy pierwszą grupę.][6 wierszy, pierwszy `NULL | 50000.00`.]

#zadanie("20")[Wypisz trzy produkty, których sprzedano najwięcej sztuk (kolumny `product_id`,
`sold`). Posortuj wynik malejąco według liczby sztuk, a przy równej liczbie rosnąco według numeru
produktu. Uwzględnij wszystkie pozycje tabeli `order_items`, niezależnie od statusu zamówienia.
Sprawdź zapytaniem bez `LIMIT`, czy czwarty produkt ma tyle samo sprzedanych sztuk co trzeci.][3 wiersze:
`23 | 12`, `15 | 11`, `21 | 11`.]

#zadanie("21")[Policz klientów zarejestrowanych w każdym roku (kolumny `year`, `customer_count`).
Wiersze pogrupuj według wyrażenia z funkcją `EXTRACT`, a wynik posortuj rosnąco według roku.][3 wiersze, pierwszy
`2023 | 4`.]

#zadanie("22*")[Policz zamówienia złożone w każdym miesiącu 2026 roku (kolumny `month`, `order_count`).
Posortuj wynik rosnąco według miesiąca. Kolumna `month` zawiera numer miesiąca od 1 do 12. Sprawdź, których
miesięcy brakuje w wyniku i z czego to wynika.][9 wierszy, pierwszy `1 | 3`.]

#zadanie("23*")[Wypisz klientów, którzy złożyli co najmniej trzy zamówienia: numer klienta, liczbę
zamówień i datę ostatniego zamówienia (kolumny `customer_id`, `order_count`, `last_order`).
Uwzględnij wszystkie zamówienia niezależnie od statusu. Posortuj
malejąco według liczby zamówień, a przy równej liczbie rosnąco według numeru klienta.][5 wierszy,
pierwszy `18 | 5 | 2026-10-16`, drugi `4 | 4 | 2026-07-18`.]

= Budowa zapytania i typowe błędy <roz-podsumowanie>

Części zapytania zapisuje się w poniższej kolejności. W zapytaniu do tabeli obowiązkowe są tylko
`SELECT` i `FROM`, a pozostałe części można pominąć. Zapytanie, które nie odczytuje danych z tabeli,
np. `SELECT version();`, nie wymaga części `FROM`.

```sql
SELECT kolumny_i_wyrazenia
FROM tabela
WHERE warunek_dla_wierszy
GROUP BY kolumny_grupujace
HAVING warunek_dla_grup
ORDER BY kolumny_sortowania
LIMIT n OFFSET m;
```

Słowo `DISTINCT` zapisuje się bezpośrednio po `SELECT`, np. `SELECT DISTINCT city`. Kolejność
zapisu różni się od kolejności przetwarzania pokazanej na @rys-kolejnosc[rysunku]. Zapis
w innej kolejności, np. `HAVING` przed `GROUP BY`, kończy się komunikatem
`syntax error at or near "GROUP"`.

Typowe komunikaty błędów zestawiono w tabeli poniżej.

#table(
  columns: (1.2fr, 1fr, 1fr),
  table.header[Komunikat][Przyczyna][Poprawka],
  [`relation "produkty" does not exist`], [błędna nazwa tabeli], [sprawdzić nazwę w panelu _Tabele_
    lub w drzewie bazy],
  [`column "nazwa" does not exist`], [błędna nazwa kolumny], [sprawdzić nazwę w panelu _Tabele_
    lub w drzewie bazy],
  [`column "kraków" does not exist`], [tekst bez apostrofów], [ująć tekst w apostrofy, np. `'Kraków'`],
  [`column "Kraków" does not exist`], [tekst w cudzysłowie], [zastąpić cudzysłów apostrofami],
  [`unterminated quoted string`], [brak zamykającego apostrofu; dalsze polecenia z pola nie zostają
    wykonane], [dopisać apostrof],
  [`syntax error at or near "SELECT"`], [brak średnika na końcu poprzedniego zapytania], [dopisać
    średnik],
  [`syntax error at or near "FROM"`], [przecinek po ostatniej kolumnie], [usunąć przecinek],
  [`aggregate functions are not allowed in WHERE`], [funkcja agregująca w `WHERE`], [przenieść
    warunek do `HAVING`],
  [`column "products.name" must appear in the GROUP BY clause ...`], [kolumna spoza `GROUP BY`
    w `SELECT`], [usunąć kolumnę albo dodać ją do `GROUP BY`],
  [`column "stock_value" does not exist`], [alias w `WHERE`], [powtórzyć wyrażenie],
)

Serwer zainstalowany instalatorem może wyświetlać te komunikaty po polsku. Niektóre błędy nie
powodują komunikatu i są widoczne tylko jako błędny wynik. Należą do nich: brak przecinka między kolumnami
(drugie słowo staje się aliasem), porównanie `= NULL` zamiast `IS NULL`, połączenie `AND` z `OR` bez
nawiasów oraz tekst zapisany inną wielkością liter albo bez polskich znaków.

= Praca w terminalu: psql <roz-psql>

Ta część dotyczy serwera zainstalowanego instalatorem PostgreSQL albo uruchomionego w Dockerze.
Konsola SQL w przeglądarce nie udostępnia terminala.

#pojecie("psql")[Program kliencki PostgreSQL działający w terminalu. Wysyła polecenia SQL do serwera
i wypisuje wyniki jako tekst. Ma też własne polecenia zaczynające się od ukośnika odwrotnego `\`.]

#krok[
  Połącz się z bazą `sklep` programem `psql`. W wariancie z Dockerem wykonaj:

  ```
  docker exec -it sklep-db psql -U student -d sklep
  ```

  W wariancie z instalatorem uruchom z menu _Start_ program _SQL Shell (psql)_. Program pyta kolejno
  o serwer (_Server_), bazę (_Database_), port (_Port_) i użytkownika (_Username_). Przy pytaniu
  _Database_ wpisz `sklep`, a pozostałe wartości zatwierdź klawiszem Enter. Na końcu wpisz hasło
  użytkownika `postgres`; wpisywane znaki nie są wyświetlane. Ostrzeżenie o stronie kodowej
  (_Console code page ... differs from Windows code page_) można pominąć, choć polskie litery mogą
  się wtedy wyświetlać niepoprawnie.
]

W poleceniu `docker exec` przełącznik `-i` przekazuje do programu dane z klawiatury, a `-t` przydziela
mu terminal; razem pozwalają pracować z `psql` interaktywnie. Znaczenie `-U` i `-d` opisano
w @roz-srodowisko[części]. Po połączeniu `psql` wyświetla znak zachęty `sklep=#`, po którym wpisuje się polecenia. Znak `#`
oznacza użytkownika z uprawnieniami administratora; zwykły użytkownik widzi `sklep=>`.

#krok[
  Wypisz listę tabel, a następnie opis tabeli `products`:

  ```
  \dt
  \d products
  ```
]

Polecenie `\dt` wypisuje tabele bazy. W wariancie z instalatorem w kolumnie _Owner_ znajduje się
`postgres`.

#konsola(```
             List of tables
 Schema |    Name     | Type  |  Owner
--------+-------------+-------+---------
 public | categories  | table | student
 public | customers   | table | student
 public | order_items | table | student
 public | orders      | table | student
 public | products    | table | student
(5 rows)
```)

#block(breakable: false)[
Polecenie `\d products` pokazuje kolumny tabeli z typami, informację, czy kolumna dopuszcza `NULL`
(wpis `not null` w kolumnie _Nullable_ oznacza, że nie dopuszcza), wartości domyślne oraz klucze
i ograniczenia (_constraints_), czyli reguły, które muszą spełniać dane w tabeli:

#konsola(```
                                    Table "public.products"
   Column    |          Type          | Collation | Nullable |             Default
-------------+------------------------+-----------+----------+----------------------------------
 id          | integer                |           | not null | generated by default as identity
 name        | character varying(100) |           | not null |
 category_id | integer                |           |          |
 price       | numeric(10,2)          |           | not null |
 stock       | integer                |           | not null | 0
 description | text                   |           |          |
Indexes:
    "products_pkey" PRIMARY KEY, btree (id)
Check constraints:
    "products_price_check" CHECK (price > 0::numeric)
    "products_stock_check" CHECK (stock >= 0)
Foreign-key constraints:
    "products_category_id_fkey" FOREIGN KEY (category_id) REFERENCES categories(id)
Referenced by:
    TABLE "order_items" CONSTRAINT "order_items_product_id_fkey" FOREIGN KEY (product_id) REFERENCES products(id)
```, size: 6.3pt)
]

Opis zgadza się ze schematem z @rys-schemat[rysunku]. Ograniczenie `products_pkey` to klucz główny,
a `products_category_id_fkey` to klucz obcy do tabeli `categories`. Ograniczenia `CHECK` wymagają,
aby cena była większa od zera, a liczba sztuk nie była ujemna.

#krok[
  Wykonaj zapytanie i zakończ pracę programu:

  ```
  SELECT name, price FROM products ORDER BY price DESC LIMIT 3;
  \q
  ```
]

Program wypisuje wynik zapytania:

#konsola(```
          name          |  price
------------------------+---------
 Rower stacjonarny      | 1499.00
 Monitor 27 cali        | 1299.00
 Klawiatura mechaniczna |  389.00
(3 rows)
```)

Program `psql` wysyła polecenie SQL do serwera dopiero po średniku; bez średnika czeka na dalszą część
polecenia w kolejnej linii. Wartość `NULL` program `psql` wyświetla jako puste pole. Polecenia z ukośnikiem obsługuje sam program `psql`, a serwer
ich nie otrzymuje. Nie kończą się średnikiem i nie działają w konsoli w przeglądarce ani w oknie _Query Tool_ programu pgAdmin. Polecenie `\q` kończy pracę programu.

= Pytania kontrolne

Pytania służą do samodzielnego sprawdzenia wiadomości; odpowiedzi się nie oddaje.

+ Czym różni się klucz główny od klucza obcego? Które kolumny tabeli `order_items` są jednocześnie
  częścią klucza głównego i kluczami obcymi? Jakiego typu powiązanie łączy zamówienia z produktami
  i dlaczego baza zapisuje je w osobnej tabeli `order_items`?
+ Dlaczego warunek `city = NULL` nie zwraca żadnego wiersza, a zapytanie nie kończy się błędem?
+ Dlaczego w tabeli `customers` funkcja `count(*)` daje inny wynik niż `count(city)`?
+ Dlaczego warunek `category_id = 1 OR category_id = 4 AND price < 100` zwraca produkty droższe niż
  100 zł?
+ Ile zamówień może mieć jeden klient, a do ilu klientów należy jedno zamówienie? Które symbole na
  @rys-schemat[rysunku] to pokazują i dlaczego przy tabeli `categories` znajduje się inny symbol niż
  przy tabeli `customers`?
+ Czym różni się `WHERE` od `HAVING`? Dlaczego warunek `count(*) >= 6` nie może się znaleźć w `WHERE`?
+ Dlaczego aliasu z `SELECT` można użyć w `ORDER BY`, a w `WHERE` nie?
+ Dlaczego zapytanie z `LIMIT` bez `ORDER BY` nie daje przewidywalnego wyniku? Co jeszcze trzeba
  dodać, gdy wartości w kolumnie sortowania się powtarzają?

#v(1.5em)
#upel-test("Test 4: pytania kontrolne", [pytań kontrolnych], 495615)

#ramka("DALSZA PRAKTYKA", accent, accent-light)[
  #set text(9.5pt)
  Dokumentacja PostgreSQL 18 opisuje zapytania w rozdziale
  #link("https://www.postgresql.org/docs/18/queries.html")[Queries], a funkcje agregujące
  w rozdziale #link("https://www.postgresql.org/docs/18/functions-aggregate.html")[Aggregate
  Functions]. Bazę sklepu można wykorzystać do samodzielnego formułowania zapytań, np. o to, który produkt
  ma najwyższą wartość w magazynie albo w którym roku złożono najwięcej zamówień.
]
