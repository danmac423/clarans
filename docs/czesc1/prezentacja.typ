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
#align(horizon)[
  #text(size: 40pt, weight: "bold", fill: accent)[Grupowanie algorytmem CLARANS]

  #text(size: 24pt)[Projekt implementacji]

  #v(1em)
  // Uzupełnij przed prezentacją.
  #text(size: 18pt, fill: soft)[Imię i nazwisko, nr albumu \ Projekt z przedmiotu MED, część 1]
]

// ---------------------------------------------------------------- 2
// MÓWIĘ: co to jest medoid i czym różni się od środka w k-means (zawsze istniejący obiekt).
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
// MÓWIĘ: sąsiad = ten sam zbiór medoidów z jednym wymienionym. PAM sprawdza wszystkich sąsiadów.
#slide[CLARANS sprawdza tylko losową próbę sąsiadów][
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
        stroke: 1.5pt + color, radius: 6pt, inset: 9pt, width: 6.6cm, label,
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
// MÓWIĘ: każdy obiekt idzie do kandydata albo do najlepszego z pozostałych medoidów.
#slide[Cztery przypadki z artykułu to jeden wzór][
  Zamieniamy medoid $O_m$ na kandydata $O_p$. Obiekt $O_j$ wybiera bliższy z dwóch: kandydata albo najlepszy z pozostałych medoidów $O_(j,2)$.

  $ T C_(m p) = sum_j [ min(d(O_j, O_p), d(O_j, O_(j,2))) - d_1(j) ] $

  #v(0.2em)
  - $d_1(j)$: odległość do obecnego najbliższego medoidu
  - $T C_(m p) < 0$ oznacza, że zamiana się opłaca
  - wystarczy pamiętać *dwie najmniejsze odległości* każdego obiektu
]

// ---------------------------------------------------------------- 5
#slide[Każdy krok algorytmu ma odpowiadającą mu funkcję][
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
  *Technologie:* Python 3.14, NumPy do operacji na tablicach, pytest do testów. Bez gotowych bibliotek do grupowania.
]

// ---------------------------------------------------------------- 6
// MÓWIĘ: dlaczego nie macierz n x n - dla 100 tys. obiektów to około 80 GB.
#slide[Przechowujemy indeksy i odległości, a nie macierz $n times n$][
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
// MÓWIĘ: L i Z nie są znane z góry. Znamy tylko minimum: każde przeszukiwanie kończy się pełną serią prób.
#slide[Koszt oceny sąsiada nie zależy od liczby grup][
  $ T = underbrace(L dot O(n d), "oceny sąsiadów") + underbrace(("numlocal" + Z) dot O(k n d), "przypisania obiektów") $

  #align(center, text(size: 17pt, fill: soft)[$L$ – liczba ocenionych sąsiadów, $Z$ – liczba przyjętych zamian])

  #v(0.3em)
  - $L >= "numlocal" dot "maxneighbor"$
  - domyślny `maxneighbor` to 1,25% sąsiadów, ale nie mniej niż 250
  - dla `letter`: 6 491 zamiast 519 324 sprawdzanych sąsiadów
  - dla dużych zbiorów domyślny `maxneighbor` rośnie razem z $n$
]

// ---------------------------------------------------------------- 8
#slide[Pięć zbiorów: sztuczne i rzeczywiste, małe i duże][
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
#slide[Eksperymenty odpowiedzą na cztery pytania][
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
  *Miary:* czas i liczba ocen, koszt, zgodność z klasami (ARI). \
  Co najmniej 10 uruchomień każdej konfiguracji z różnymi ziarnami.
]

// ---------------------------------------------------------------- 10
#slide[Do ustalenia][
  + Czy zakres bez obiektów wielokątnych jest wystarczający?
  + Czy wybrane zbiory i eksperymenty są odpowiednie?

  #v(1.2em)
  #text(size: 15pt, fill: soft)[
    Literatura: R. T. Ng, J. Han, _CLARANS: A Method for Clustering Objects for Spatial Data Mining_, IEEE Transactions on Knowledge and Data Engineering, 14(5), 2002.
  ]
]
