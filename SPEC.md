# CLARANS – plan implementacji

Źródło: R. T. Ng, J. Han, *CLARANS: A Method for Clustering Objects for Spatial Data Mining*, IEEE TKDE 14(5), 2002 (`docs/DM clustring Clarans.pdf`).
Wymagania projektu: `docs/Projekt MED_2026z_rb.pdf`.

## Terminy

- **17.12.2026** – część 1 (projekt implementacji). Termin prezentacji trzeba wcześniej uzgodnić z prowadzącym i wgrać dokumentację.
- **21.01.2027** – część 2 (cały projekt).

Przyjęta kolejność: najpierw jądro algorytmu, potem dokumentacja części 1.

## Zakres

- W zakresie: CLARANS dla obiektów punktowych (rozdziały 2.2, 3.1, 3.2).
- Wstępnie poza zakresem: wielokąty (rozdział 4), implementacje PAM i CLARA.
- Do potwierdzenia z prowadzącym: czy taki zakres wystarcza.

## Algorytm

- Węzeł grafu to zbiór `k` medoidów. Sąsiad różni się od węzła jednym medoidem.
- Koszt węzła to suma odległości każdego obiektu do najbliższego medoidu.
- Dla każdego obiektu pamiętamy najbliższy i drugi najbliższy medoid. Różnicę kosztu zamiany `Om → Op` liczymy z czterech przypadków (wzory 1–5) w czasie O(n).
- Pętla (rozdział 3.2): po każdej poprawie licznik sąsiadów `j` wraca do 1. Po `maxneighbor` kolejnych nieudanych próbach węzeł jest minimum lokalnym. Powtarzamy `numlocal` razy i zwracamy najlepszy węzeł.

### Parametry

| Parametr | Domyślnie |
|---|---|
| `k` | podaje użytkownik |
| `numlocal` | 2 |
| `maxneighbor` | `k(n−k)`, jeśli `k(n−k) ≤ 250`; w przeciwnym razie `max(1,25% · k(n−k), 250)` |
| `metric` | euklidesowa (dostępna też Manhattan) |
| `seed` | opcjonalny, dla powtarzalności eksperymentów |

## Kroki

Pliki w `src/clarans/`.

- [ ] 1. Reprezentacja danych i odległości – `distance.py`
- [ ] 2. Przypisanie obiektów (najbliższy i drugi najbliższy medoid) i koszt całkowity – `clustering.py`
- [ ] 3. Różnica kosztu dla zamiany `Om → Op` – `clustering.py`
- [ ] 4. Pętla CLARANS – `clarans.py`
- [ ] 5. Testy – `tests/`
- [ ] 6. Wczytywanie zbiorów i CLI – `io.py`, `main.py`

Przykładowy kod szablonu (`services/greeter.py`, `services/formatting.py`) można usunąć.

## Weryfikacja

- Różnica kosztu z kroku 3 jest równa różnicy dwóch pełnych kosztów (losowe dane i zamiany).
- Ten sam `seed` daje ten sam wynik.
- Na małym zbiorze z wyraźnymi klastrami algorytm znajduje oczekiwany podział.

## Otwarte decyzje

- **NumPy** (propozycja, niezatwierdzona): dane i odległości w NumPy, logika CLARANS własna. Czysty Python będzie wyraźnie wolniejszy w testach skalowalności.
