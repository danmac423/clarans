// Kompilacja: typst compile prezentacja.typ
// Komentarze "MÓWIĘ" to notatki dla prowadzącego prezentację, nie pojawiają się w PDF.

#let accent = rgb("#1f4e79")
#let warm = rgb("#c55a11")
#let soft = luma(110)

#set document(title: "CLARANS – projekt implementacji")
#set page(
  paper: "presentation-16-9",
  margin: (x: 2cm, top: 1.6cm, bottom: 1.5cm),
  footer: context if counter(page).get().first() > 1 {
    set text(size: 12pt, fill: soft)
    [CLARANS – projekt implementacji #h(1fr) #counter(page).display()]
  },
)
#set text(lang: "pl", size: 20pt, hyphenate: false)
#set par(leading: 0.6em)
#set list(spacing: 0.9em)
#set enum(spacing: 0.75em)
#set table(stroke: (x: none, y: 0.6pt + luma(190)), inset: (x: 8pt, y: 9pt), align: left + horizon)
#show table.cell.where(y: 0): set text(weight: "bold", fill: accent)

#let slide(title, body) = {
  pagebreak(weak: true)
  text(size: 28pt, weight: "bold", fill: accent, title)
  v(0.5em)
  body
}

// ---------------------------------------------------------------- 1
// MÓWIĘ: przedstawiam się i temat: grupowanie algorytmem CLARANS (Ng i Han, 1994).
// MÓWIĘ: to część 1 projektu, czyli projekt implementacji. Powiem, co zrobię, jak i jak sprawdzę, że działa.
// MÓWIĘ: kod rdzenia algorytmu już istnieje, dziś pokazuję założenia, strukturę i plan eksperymentów.
#align(horizon)[
  #text(size: 40pt, weight: "bold", fill: accent)[Grupowanie algorytmem CLARANS]

  #text(size: 24pt)[Projekt implementacji]

  #v(1em)
  // Uzupełnij przed prezentacją.
  #text(size: 18pt, fill: soft)[Daniel Machniak, 325190 \ Projekt z przedmiotu MED, część 1]
]

// ---------------------------------------------------------------- 2
// MÓWIĘ: medoid to obiekt ze zbioru danych, który reprezentuje grupę. W k-means środek to średnia, może leżeć
// MÓWIĘ: w miejscu, gdzie nie ma żadnego punktu. Medoid zawsze jest prawdziwym obiektem, więc działa z dowolną odległością
// MÓWIĘ: i jest odporniejszy na wartości odstające.
// MÓWIĘ: wzór: dla każdego obiektu bierzemy odległość do najbliższego medoidu i sumujemy. Im mniej, tym lepiej.
// MÓWIĘ: zakres: tylko punkty w przestrzeni liczbowej, dwie odległości. Wielokąty i kategorie z artykułu pomijam,
// MÓWIĘ: bo wymagałyby innych miar odległości. PAM i CLARA to tylko punkty odniesienia, nie implementuję ich.
#slide[Cel: wybrać $k$ obiektów, które najlepiej reprezentują dane][
  Szukamy $k$ medoidów, dla których suma odległości obiektów do najbliższego medoidu jest najmniejsza:

  $ "koszt"(M) = sum_(j=1)^n min_(m in M) d(O_j, O_m) $

  #v(0.3em)
  #grid(
    columns: (1fr, 1fr),
    gutter: 1.5cm,
    [
      *W zakresie*
      - CLARANS dla obiektów punktowych
      - odległość euklidesowa i Manhattan
      - badanie parametrów i skalowalności
    ],
    [
      *Poza zakresem*
      - obiekty wielokątne
      - atrybuty kategoryczne
      - własne implementacje PAM i CLARA
    ],
  )
]

// ---------------------------------------------------------------- 3
// MÓWIĘ: patrzymy na graf: węzeł to zbiór $k$ medoidów, sąsiad to ten sam zbiór z jednym wymienionym medoidem.
// MÓWIĘ: sąsiadów jest $k(n-k)$: wybieram, który z $k$ medoidów wyrzucić, i którym z $n-k$ pozostałych obiektów go zastąpić.
// MÓWIĘ: PAM w każdym kroku sprawdza wszystkich sąsiadów, więc jest dokładny, ale wolny.
// MÓWIĘ: CLARANS losuje sąsiadów. Gdy jest lepszy, przechodzę do niego i zaczynam liczyć próby od zera.
// MÓWIĘ: gdy `maxneighbor` kolejnych losowych sąsiadów nie poprawia kosztu, uznaję to za minimum lokalne.
// MÓWIĘ: całość powtarzam `numlocal` razy z różnych startów, bo jedno minimum lokalne może być słabe.
// MÓWIĘ: dwa parametry to kompromis jakość kontra czas, dokładnie to zbadam w eksperymentach.
#slide[CLARANS][
  #grid(
    columns: (1.25fr, 1fr),
    gutter: 1.2cm,
    [
      + Wybierz losowe $k$ medoidów.
      + Wylosuj sąsiada: zamień jeden medoid na inny obiekt.
      + Jeśli koszt spada, przyjmij zamianę i licz próby od nowa.
      + Po `maxneighbor` próbach bez poprawy: minimum lokalne.
      + Powtórz `numlocal` razy i zwróć najlepszy wynik.
    ],
    align(center)[
      #let node(label, color) = box(
        stroke: 1.5pt + color,
        radius: 6pt,
        inset: 9pt,
        width: 6.6cm,
        label,
      )
      #node([obecne medoidy \ ${A, B, C}$], accent)
      #v(-0.3em)
      #text(fill: soft, size: 16pt)[$arrow.b$ zamiana $B arrow.r D$]
      #v(-0.3em)
      #node([sąsiad \ ${A, D, C}$], warm)
      #v(0.4em)
      #text(size: 17pt)[Każdy węzeł ma $k(n-k)$ sąsiadów]
    ],
  )
]

// ---------------------------------------------------------------- 4
// MÓWIĘ: pytanie: o ile zmieni się koszt, jeśli wymienię medoid $O_m$ na kandydata $O_p$?
// MÓWIĘ: nie liczę kosztu od zera. Dla każdego obiektu sprawdzam, co się z nim stanie.
// MÓWIĘ: obiekt wybiera bliższy z dwóch: kandydata albo najlepszego z pozostałych medoidów.
// MÓWIĘ: jeśli jego medoidem był $O_m$, to po zamianie idzie do kandydata albo do drugiego najbliższego.
// MÓWIĘ: jeśli miał inny medoid, to zmieni grupę tylko wtedy, gdy kandydat jest bliżej.
// MÓWIĘ: wzór łączy te przypadki w jedną sumę. Wynik ujemny to poprawa, więc zamianę przyjmuję.
// MÓWIĘ: dlatego wystarczy pamiętać dla każdego obiektu dwie najmniejsze odległości do medoidów.
#slide[Koszt zamiany][
  Zamieniamy medoid $O_m$ na kandydata $O_p$. Obiekt $O_j$ wybiera bliższy z dwóch: kandydata albo najlepszy z pozostałych medoidów $O_(j,2)$.

  $ T C_(m p) = sum_j [ min(d(O_j, O_p), d(O_j, O_(j,2))) - d_1(j) ] $

  #v(0.2em)
  - $d_1(j)$: odległość do obecnego najbliższego medoidu
  - $T C_(m p) < 0$ oznacza, że zamiana się opłaca
  - wystarczy pamiętać *dwie najmniejsze odległości* każdego obiektu
]

// ---------------------------------------------------------------- 5
// MÓWIĘ: podział na pięć funkcji, każda odpowiada fragmentowi pseudokodu z artykułu (kolumna z krokami).
// MÓWIĘ: `fit` to pętla zewnętrzna: `numlocal` razy uruchamia przeszukiwanie i pamięta najlepszy wynik.
// MÓWIĘ: `_search_local` schodzi do minimum lokalnego: losuje sąsiada, ocenia, przyjmuje lub odrzuca.
// MÓWIĘ: `swap_cost` to serce algorytmu, czyli wzór z poprzedniego slajdu. `assign` buduje tablice odległości od nowa.
// MÓWIĘ: dzięki takiemu podziałowi każdą funkcję da się przetestować osobno w pytest.
// MÓWIĘ: Python i NumPy, bo odległości do wszystkich obiektów liczę jedną operacją na tablicy, bez pętli po punktach.
#slide[Funkcje][
  #set text(size: 18pt)
  #table(
    columns: (auto, 1fr, auto),
    table.header[Funkcja][Zadanie][Kroki w artykule],
    [`Clarans.fit`], [powtarza przeszukiwanie, zapamiętuje najlepsze], [1, 7, 8],
    [`_search_local`], [przechodzi do minimum lokalnego], [2, 3, 5, 6],
    [`_random_neighbor`], [losuje zamianę], [4],
    [`swap_cost`], [oblicza $T C_(m p)$], [4, wzory 1–5],
    [`assign`], [przypisuje obiekty do medoidów], [2, 5],
  )
  #v(0.3em)
  *Technologie:* Python 3.14, NumPy do operacji na tablicach, pytest do testów.
]

// ---------------------------------------------------------------- 6
// MÓWIĘ: dlaczego nie macierz odległości $n times n$: dla 100 tys. obiektów to około 80 GB. Liczę odległości na bieżąco.
// MÓWIĘ: medoidy trzymam jako listę $k$ indeksów, więc zamiana to podmiana jednej liczby.
// MÓWIĘ: trzy tablice długości $n$ opisują stan: `nearest` to numer grupy, `nearest_distance` to $d_1$,
// MÓWIĘ: a `second_distance` to odległość do drugiego najbliższego medoidu, czyli dokąd obiekt pójdzie po utracie swojego.
// MÓWIĘ: suma `nearest_distance` jest od razu kosztem całego rozwiązania.
// MÓWIĘ: pamięć rośnie liniowo z $n$, nie kwadratowo.
#slide[Struktury danych][
  #set text(size: 18pt)
  #table(
    columns: (auto, auto, 1fr),
    table.header[Dane][Postać][Po co],
    [dane źródłowe], [tablica $(n, d)$], [szybkie liczenie odległości],
    [medoidy], [lista $k$ indeksów], [zamiana to podmiana jednej liczby],
    [`nearest`], [tablica $(n)$], [numer grupy obiektu],
    [`nearest_distance`], [tablica $(n)$], [$d_1(j)$, suma daje koszt],
    [`second_distance`], [tablica $(n)$], [odległość, gdy obiekt straci swój medoid],
  )
]

// ---------------------------------------------------------------- 7
// MÓWIĘ: ocena nie zależy od k, bo pamiętamy odległości do dwóch najbliższych medoidów.
// MÓWIĘ: L i Z zależą od danych i losowania, więc nie są znane z góry.
// MÓWIĘ: oceniam sąsiada w $O(n d)$, bo dla każdego z $n$ obiektów liczę jedną odległość do kandydata ($d$ wymiarów).
// MÓWIĘ: resztę mam w tablicach. Przypisanie od zera kosztuje więcej, $O(k n d)$, ale robię je tylko na starcie i po przyjętej zamianie.
// MÓWIĘ: wniosek: przyjęte zamiany są rzadkie w porównaniu z ocenami, więc dominuje tani człon.
// MÓWIĘ: czas rośnie liniowo z $n$ przy ustalonej liczbie ocen. Zmierzę to w eksperymencie ze skalowalnością.
#slide[Złożoność][
  #table(
    columns: (1fr, auto, auto),
    table.header[Operacja][Kiedy][Czas],
    [ocena sąsiada (`swap_cost`)], [dla każdego sąsiada], [$O(n d)$],
    [przypisanie obiektów (`assign`)], [na starcie i po zamianie], [$O(k n d)$],
  )

  #v(0.6em)
  $ T = L dot O(n d) + ("numlocal" + Z) dot O(k n d) $

  #align(center, text(size: 17pt, fill: soft)[$L$ – liczba ocenionych sąsiadów, $Z$ – liczba przyjętych zamian])
]

// ---------------------------------------------------------------- 8
// MÓWIĘ: wszystkie zbiory mają znane klasy, więc mogę porównać wynik grupowania z prawdą (ARI).
// MÓWIĘ: `R15` i `D31` to dane 2D z wyraźnymi grupami, dobrze je widać na wykresie. `D31` ma 31 grup, więc sprawdza duże $k$.
// MÓWIĘ: `s-set1` ma nakładające się grupy, więc jest trudniejszy i dobry do badania parametrów.
// MÓWIĘ: `wine` to małe dane rzeczywiste z 13 cechami, żeby nie opierać się tylko na danych sztucznych.
// MÓWIĘ: `letter` ma 20 tys. obiektów i 16 wymiarów, służy do skalowalności.
// MÓWIĘ: wszystko z repozytorium clustering-benchmark, więc wyniki można porównać z literaturą.
#slide[Zbiory danych][
  #set text(size: 18pt)
  #table(
    columns: (auto, auto, auto, auto, 1fr),
    table.header[Zbiór][$n$][$d$][Klasy][Zastosowanie],
    [`R15`], [600], [2], [15], [wpływ $k$, wizualizacja],
    [`D31`], [3 100], [2], [31], [zachowanie przy dużym $k$],
    [`s-set1`], [5 000], [2], [15], [wpływ parametrów],
    [`wine`], [178], [13], [3], [małe dane rzeczywiste],
    [`letter`], [20 000], [16], [26], [skalowalność],
  )
  #v(0.3em)
  Źródło: repozytorium _clustering-benchmark_
]

// ---------------------------------------------------------------- 9
// MÓWIĘ: ARI = zgodność z klasami, 1 to identyczny podział, około 0 to poziom losowy.
// MÓWIĘ: sylwetka ocenia podział bez klas, od -1 do 1. Potrzebna przy $k$, bo koszt zawsze maleje ze wzrostem $k$.
// MÓWIĘ: homogeniczność spada, gdy algorytm łączy różne klasy w jedną grupę, kompletność, gdy rozdziela jedną klasę na kilka. ARI tego nie rozróżnia.
// MÓWIĘ: cztery eksperymenty, każdy to jedno pytanie. Zmieniam jeden parametr, resztę trzymam stałą.
// MÓWIĘ: `maxneighbor`: oczekuję, że więcej sąsiadów daje niższy koszt, ale dłuższy czas. Szukam miejsca, gdzie zysk zanika.
// MÓWIĘ: `numlocal`: podobnie, kilka restartów powinno wystarczyć. Zobaczę, czy kolejne cokolwiek dają.
// MÓWIĘ: $k$: sprawdzam, co robi algorytm przy za małym i za dużym $k$, na przykład czy łączy lub dzieli prawdziwe grupy.
// MÓWIĘ: skalowalność: czas w funkcji $n$ i $d$ na `letter`, porównany z oszacowaniem ze slajdu o złożoności.
// MÓWIĘ: poprawność: porównuję z gotową biblioteką scikit-clarans. Wyniki losowe, więc porównuję rozkłady kosztu z 10 uruchomień,
// MÓWIĘ: a dla tych samych medoidów koszt musi być równy co do zaokrągleń.
// MÓWIĘ: PAM: dokładny, ale wolny, więc tylko małe zbiory. Pytam, ile jakości tracę na rzecz szybkości. Używam gotowego KMedoids z scikit-learn-extra.
// MÓWIĘ: algorytm jest losowy, więc każdą konfigurację uruchamiam co najmniej 10 razy z różnymi ziarnami i pokazuję średnią z rozrzutem.
#slide[Eksperymenty][
  #set text(size: 18pt)
  #table(
    columns: (auto, 1fr, auto),
    table.header[Badamy][Pytanie][Zbiory],
    [`maxneighbor`], [Ilu sąsiadów warto sprawdzać?], [`s-set1`, `D31`, `wine`],
    [`numlocal`], [Ile razy warto zaczynać od nowa?], [`s-set1`, `D31`, `wine`],
    [$k$], [Co się dzieje przy złej liczbie grup?], [`R15`, `s-set1`],
    [skalowalność], [Jak czas zależy od $n$ i $d$?], [`letter`],
  )
  #v(0.3em)
  *Porównania:* z `scikit-clarans` (poprawność) i z PAM (jakość i czas), na małych zbiorach. \
  *Miary:* czas i liczba ocen, koszt, zgodność z klasami (ARI), sylwetka, homogeniczność i kompletność. \
  Co najmniej 10 uruchomień każdej konfiguracji z różnymi ziarnami.
]

// ---------------------------------------------------------------- 10
// #slide[Do ustalenia][
//   + Czy zakres bez obiektów wielokątnych jest wystarczający?
//   + Czy wybrane zbiory i eksperymenty są odpowiednie?

// ]
