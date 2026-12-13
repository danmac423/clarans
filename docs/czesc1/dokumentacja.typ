#set document(title: "CLARANS – projekt implementacji")
#set page(paper: "a4", margin: 2.3cm, numbering: "1")
#set text(lang: "pl", size: 10.5pt)
#set par(justify: true)
#set heading(numbering: "1.1")
#set table(stroke: 0.5pt + luma(170), inset: 6pt, align: left + horizon)
#show table.cell.where(y: 0): strong
#show table: set par(justify: false)
#show figure.where(kind: table): set figure.caption(position: top)
#show figure: set block(breakable: false)
#show raw.where(block: true): block.with(fill: luma(245), inset: 8pt, radius: 3pt, width: 100%, breakable: false)

#align(center)[
  #text(size: 17pt, weight: "bold")[Grupowanie algorytmem CLARANS]
  #v(0.2em)
  #text(size: 12pt)[Projekt z przedmiotu MED, część 1: projekt implementacji]
  #v(0.2em)
  // Uzupełnij przed oddaniem.
  Imię i nazwisko, nr albumu
]

#v(0.8em)

= Cel i zakres

Celem projektu jest samodzielna implementacja algorytmu CLARANS @ng2002 i zbadanie jego własności: czasu wykonania, wpływu parametrów na wyniki oraz skalowalności względem liczby rekordów i atrybutów.

*Definicja problemu.* Dany jest zbiór $n$ obiektów opisanych $d$ atrybutami liczbowymi, funkcja odległości #box[$d(dot, dot)$] i liczba grup $k$. Należy wybrać $k$ obiektów ze zbioru, nazywanych medoidami, tak aby suma odległości wszystkich obiektów do najbliższego medoidu była jak najmniejsza:

$ "koszt"(M) = sum_(j=1)^n min_(m in M) d(O_j, O_m), quad |M| = k $

Każdy obiekt należy do grupy swojego najbliższego medoidu.

*Zakres obejmuje:*
- algorytm CLARANS dla obiektów punktowych (rozdziały 2.2 i 3.1–3.3 artykułu),
- odległość euklidesową i Manhattan, z możliwością dodania kolejnych,
- wczytywanie zbiorów danych i uruchamianie z wiersza poleceń,
- eksperymenty na publicznie dostępnych zbiorach.

*Poza zakresem* są obiekty wielokątne (rozdział 4 artykułu), atrybuty kategoryczne oraz własne implementacje algorytmów PAM i CLARA.

= Algorytm

== Przeszukiwanie grafu

CLARANS przeszukuje graf $G_(n,k)$, którego węzłem jest zbiór $k$ medoidów. Dwa węzły są sąsiadami, jeśli różnią się dokładnie jednym medoidem, więc każdy węzeł ma $k(n-k)$ sąsiadów. PAM sprawdza w każdym kroku wszystkich sąsiadów, a CLARANS tylko ich losową próbę, losowaną na nowo w każdym kroku.

+ Ustaw $i = 1$ i $"mincost" = infinity$.
+ Wybierz losowy węzeł jako bieżący.
+ Ustaw $j = 1$.
+ Wylosuj sąsiada bieżącego węzła i oblicz różnicę kosztów.
+ Jeśli sąsiad jest tańszy, staje się węzłem bieżącym; wróć do kroku 3.
+ W przeciwnym razie zwiększ $j$; jeśli $j <= "maxneighbor"$, wróć do kroku 4.
+ Bieżący węzeł jest minimum lokalnym. Jeśli jest tańszy niż $"mincost"$, zapamiętaj go.
+ Zwiększ $i$. Jeśli $i > "numlocal"$, zwróć najlepszy węzeł, w przeciwnym razie wróć do kroku 2.

Wynik zależy od losowania i nie ma gwarancji, że jest minimum globalnym.

== Różnica kosztu zamiany

Najczęstszą operacją jest ocena zamiany medoidu $O_m$ na obiekt $O_p$. Niech $O_(j,2)$ oznacza najbliższy obiektowi $O_j$ medoid inny niż $O_m$. Artykuł wyróżnia cztery przypadki:

#figure(
  table(
    columns: (auto, auto, 1fr, auto),
    table.header[Przypadek][Obecna grupa $O_j$][Warunek][Zmiana $C_(j m p)$],
    [1], [$O_m$], [$d(O_j, O_p) >= d(O_j, O_(j,2))$], [$d(O_j, O_(j,2)) - d(O_j, O_m)$],
    [2], [$O_m$], [$d(O_j, O_p) < d(O_j, O_(j,2))$], [$d(O_j, O_p) - d(O_j, O_m)$],
    [3], [$O_(j,2)$], [$d(O_j, O_p) >= d(O_j, O_(j,2))$], [$0$],
    [4], [$O_(j,2)$], [$d(O_j, O_p) < d(O_j, O_(j,2))$], [$d(O_j, O_p) - d(O_j, O_(j,2))$],
  ),
  caption: [Przypadki przy zamianie $O_m$ na $O_p$ (wzory 1–4 w @ng2002)],
)

We wszystkich przypadkach obiekt trafia do bliższego z dwóch: $O_p$ albo $O_(j,2)$. Cztery przypadki sprowadzają się więc do jednego wzoru, który można policzyć bez instrukcji warunkowych dla poszczególnych obiektów:

$ T C_(m p) = sum_j [ min(d(O_j, O_p), d(O_j, O_(j,2))) - d_1(j) ] $

gdzie $d_1(j)$ to odległość $O_j$ do jego obecnego najbliższego medoidu. Sumowanie obejmuje wszystkie obiekty, także $O_m$ i $O_p$, dzięki czemu $T C_(m p)$ jest dokładną różnicą kosztów obu węzłów.

== Parametry

#figure(
  table(
    columns: (auto, 1fr, auto),
    table.header[Parametr][Znaczenie][Wartość domyślna],
    [`n_clusters`], [liczba grup $k$, $1 <= k < n$], [brak],
    [`numlocal`], [liczba minimów lokalnych do znalezienia], [2],
    [`maxneighbor`], [liczba kolejnych sąsiadów bez poprawy, po której węzeł uznaje się za minimum lokalne], [wzór poniżej],
    [`metric`], [funkcja odległości], [euklidesowa],
    [`seed`], [ziarno generatora, zapewnia powtarzalność], [losowe],
  ),
  caption: [Parametry wejściowe],
)

Domyślne wartości pochodzą z artykułu (rozdziały 3.3.2 i 3.3.3):

$ "maxneighbor" = cases(
  k(n-k) & "gdy" k(n-k) <= 250,
  max("1,25%" dot k(n-k), 250) & "w przeciwnym razie"
) $

= Projekt implementacji

== Technologie

- *Python 3.14* – popularny język z bogatym zapleczem do analizy danych.
- *NumPy* – przechowywanie danych i operacje na całych tablicach. Sam algorytm jest implementowany bez gotowych bibliotek do grupowania.
- *uv*, *pytest*, *ruff*, *ty* – zarządzanie zależnościami, testy, kontrola stylu i typów.
- *scikit-learn* – tylko w eksperymentach, do obliczania miar jakości.

== Struktura

#figure(
  table(
    columns: (auto, 1fr),
    table.header[Moduł][Zawartość],
    [`distance.py`], [typ `Metric`, funkcje `euclidean` i `manhattan`],
    [`clustering.py`], [klasa `Assignment`, funkcje `assign` i `swap_cost`, klasa `Clarans`],
    [`io.py`], [wczytywanie plików ARFF, oddzielenie klas od atrybutów],
    [`main.py`], [interfejs wiersza poleceń],
    [`tests/`], [testy jednostkowe i testy całego algorytmu],
  ),
  caption: [Moduły],
)

#figure(
  table(
    columns: (auto, 1fr, auto),
    table.header[Funkcja lub metoda][Zadanie][Kroki algorytmu],
    [`Clarans.fit`], [uruchamia `numlocal` przeszukiwań i zapamiętuje najlepsze], [1, 7, 8],
    [`Clarans._search_local`], [przechodzi od losowego węzła do minimum lokalnego], [2, 3, 5, 6],
    [`Clarans._random_neighbor`], [losuje medoid do usunięcia i obiekt, który go zastąpi], [4],
    [`swap_cost`], [oblicza $T C_(m p)$], [4 (wzory 1–5)],
    [`assign`], [wyznacza dla każdego obiektu najbliższy medoid i odległości do dwóch najbliższych], [2, 5],
    [`Clarans._resolve_maxneighbor`], [ustala `maxneighbor` na podstawie $n$ i $k$], [1],
  ),
  caption: [Odwzorowanie kroków algorytmu na funkcje],
)

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header[Funkcja lub metoda][Wejście][Wyjście],
    [`euclidean`, `manhattan`], [dane $(n, d)$, jeden punkt lub $k$ punktów], [odległości $(n)$ lub $(k, n)$],
    [`assign`], [dane, lista medoidów, metryka], [obiekt `Assignment`],
    [`swap_cost`], [`Assignment`, pozycja usuwanego medoidu, odległości od kandydata $(n)$], [liczba $T C_(m p)$; ujemna oznacza poprawę],
    [`Clarans.fit`], [dane $(n, d)$], [numery medoidów, numery grup, koszt],
  ),
  caption: [Wejście i wyjście głównych funkcji],
)

Klasa `Clarans` ma interfejs zgodny z konwencją scikit-learn: parametry podaje się w konstruktorze, `fit` zwraca obiekt, a wyniki są w atrybutach zakończonych podkreśleniem.

```python
model = Clarans(n_clusters=15, seed=0).fit(data)
model.labels_          # numer grupy każdego obiektu
model.medoid_indices_  # numery wierszy medoidów
model.cost_            # koszt znalezionego rozwiązania
```

== Struktury danych

#figure(
  table(
    columns: (auto, auto, 1fr),
    table.header[Dane][Reprezentacja][Uzasadnienie],
    [dane źródłowe], [tablica `float64` o kształcie $(n, d)$], [odległości od jednego obiektu do wszystkich liczy jedna operacja],
    [klasy wzorcowe], [osobna tablica $(n)$], [służą tylko do oceny, algorytm ich nie otrzymuje],
    [węzeł grafu], [lista $k$ numerów wierszy], [przejście do sąsiada to podmiana jednego elementu],
    [`Assignment.nearest`], [tablica $(n)$ liczb całkowitych], [pozycja najbliższego medoidu na liście, jednocześnie numer grupy],
    [`Assignment.nearest_distance`], [tablica $(n)$], [$d_1(j)$, suma to koszt węzła],
    [`Assignment.second_distance`], [tablica $(n)$], [odległość do drugiego najbliższego medoidu],
  ),
  caption: [Struktury danych],
)

= Ocena efektywności

== Złożoność

#figure(
  table(
    columns: (1fr, auto, auto),
    table.header[Operacja][Czas][Dodatkowa pamięć],
    [ocena sąsiada (`metric` i `swap_cost`)], [$O(n d)$], [$O(n d)$],
    [przyjęcie zamiany (`assign`)], [$O(k n d)$], [$O(k n d)$],
  ),
  caption: [Złożoność podstawowych operacji],
)

*Ocena sąsiada* wymaga policzenia odległości od kandydata do wszystkich $n$ obiektów. Odległości do dotychczasowych medoidów są zapamiętane w strukturze `Assignment`, więc koszt nie zależy od $k$. Bez tego trzeba by za każdym razem liczyć odległości do wszystkich $k$ medoidów.

*Przyjęcie zamiany* wymaga ponownego przypisania obiektów, czyli policzenia odległości do wszystkich $k$ medoidów. Jest droższe, ale wykonuje się je tylko wtedy, gdy znaleziono tańszego sąsiada.

*Czas całego algorytmu* to suma kosztów obu operacji. Jeśli $L$ oznacza liczbę wszystkich ocenionych sąsiadów, a $Z$ liczbę wszystkich przyjętych zamian, to

$ T = underbrace(L dot O(n d), "oceny sąsiadów") + underbrace(("numlocal" + Z) dot O(k n d), "przypisania obiektów"). $

Przypisanie wykonuje się raz na początku każdego z `numlocal` przeszukiwań i po każdej przyjętej zamianie. Wartości $L$ i $Z$ zależą od danych i losowania, więc nie są znane z góry. Każde przeszukiwanie kończy się jednak oceną `maxneighbor` kolejnych sąsiadów bez poprawy, zatem

$ L >= "numlocal" dot "maxneighbor". $

*Wzrost liczby obiektów* wydłuża każdą ocenę proporcjonalnie do $n$. Dla dużych zbiorów domyślny `maxneighbor` również rośnie z $n$, więc przy dwukrotnie większym zbiorze ta końcowa seria ocen trwa około cztery razy dłużej. Przy stałym `maxneighbor` jej koszt rośnie liniowo.

Dla porównania PAM w każdej iteracji ocenia wszystkich $k(n-k)$ sąsiadów, co wymaga $O(k(n-k)^2)$ operacji @ng2002.

== Szacunki dla planowanych zbiorów

Tabela pokazuje, ilu sąsiadów trzeba sprawdzić, aby uznać węzeł za minimum lokalne, przy domyślnym `maxneighbor`. Przyjęto $k$ równe liczbie klas. Ostatnia kolumna to rozmiar największej tablicy tymczasowej w `assign`, czyli $k dot n dot d$ liczb po 8 bajtów.

#figure(
  table(
    columns: (auto, auto, auto, auto, auto, auto),
    align: right + horizon,
    table.header[Zbiór][PAM: $k(n-k)$][CLARANS: `maxneighbor`][Udział][Odległości: $"maxneighbor" dot n$][Pamięć `assign`],
    [`wine`], [525], [250], [47,62%], [$"4,5" dot 10^4$], [0,1 MB],
    [`R15`], [8 775], [250], [2,85%], [$"1,5" dot 10^5$], [0,1 MB],
    [`D31`], [95 139], [1 189], [1,25%], [$"3,7" dot 10^6$], [1,5 MB],
    [`s-set1`], [74 775], [934], [1,25%], [$"4,7" dot 10^6$], [1,2 MB],
    [`letter`], [519 324], [6 491], [1,25%], [$"1,3" dot 10^8$], [66,6 MB],  ),
  caption: [Szacowany koszt potwierdzenia jednego minimum lokalnego],
)


== Oczekiwana jakość

Według autorów algorytmu sprawdzanie od 1,25% do 1,5% sąsiadów daje wyniki gorsze o kilka procent od niemal pełnego przeszukiwania, a zwiększanie `numlocal` powyżej 2 niewiele poprawia @ng2002. Eksperymenty sprawdzą, czy te obserwacje potwierdzają się na innych zbiorach.

Ograniczeniem metody jest to, że każdy obiekt trafia do najbliższego medoidu. Dla grup wydłużonych lub o nieregularnych kształtach nawet minimum globalne może nie odpowiadać klasom wzorcowym.

= Plan testów

== Zbiory danych

Zbiory pochodzą z repozytorium _clustering-benchmark_ @benchmark.

#figure(
  table(
    columns: (auto, auto, auto, auto, 1fr),
    table.header[Zbiór][$n$][$d$][Klasy][Zastosowanie],
    [`R15`], [600], [2], [15], [wpływ $k$, wizualizacja wyników],
    [`D31`], [3 100], [2], [31], [zachowanie przy dużym $k$],
    [`s-set1`], [5 000], [2], [15], [wpływ parametrów],
    [`wine`], [178], [13], [3], [małe dane rzeczywiste],
    [`letter`], [20 000], [16], [26], [skalowalność względem $n$ i $d$],
  ),
  caption: [Planowane zbiory danych],
)

Atrybuty zbioru `wine` mają bardzo różne skale, dlatego przed grupowaniem zostaną zestandaryzowane. Bez tego o odległości decydowałby głównie atrybut o największych wartościach.

== Eksperymenty

#figure(
  table(
    columns: (auto, 1fr, 1fr),
    table.header[Badana własność][Zmienna][Zbiory],
    [wpływ `maxneighbor`], [od 0,5% do 5% sąsiadów; dla małego zbioru `wine` od 5% do 100%], [`s-set1`, `D31`, `wine`],
    [wpływ `numlocal`], [od 1 do 5], [`s-set1`, `D31`, `wine`],
    [wpływ $k$], [wartości wokół liczby klas], [`R15`, `s-set1`],
    [skalowalność względem $n$ i $d$], [losowe podzbiory rekordów (`maxneighbor` stałe i domyślne) oraz od 2 do 16 atrybutów], [`letter`],  ),
  caption: [Plan eksperymentów],
)

Poza badaniem wpływu $k$ liczba grup jest równa liczbie klas. W badaniu skalowalności $k$ pozostaje stałe, a oprócz całkowitego czasu podawany będzie czas przypadający na jednego ocenionego sąsiada, ponieważ liczba ocen zależy od danych i losowania.

Każda konfiguracja zostanie uruchomiona co najmniej 10 razy z różnymi ziarnami, jak w artykule. Raportowane będą średnia i rozrzut następujących miar:
- *czas wykonania* i liczba ocenionych sąsiadów,
- *koszt* rozwiązania, czyli wartość minimalizowanej funkcji,
- *Adjusted Rand Index* (ARI) – zgodność z klasami wzorcowymi; 1 oznacza identyczny podział, a wartości bliskie 0 zgodność na poziomie losowym.


#bibliography("bibliografia.yml", title: "Bibliografia", style: "ieee")
