from itertools import combinations

import numpy as np
import pytest

from clarans.clustering import Clarans, assign
from clarans.distance import euclidean

# Three well separated groups of four points.
DATA = np.array(
    [[x + dx, y + dy] for x, y in [(0, 0), (10, 0), (0, 10)] for dx, dy in [(0, 0), (1, 0), (0, 1), (2, 2)]]
)


@pytest.mark.parametrize(
    ("k", "n", "expected"),
    [
        (2, 10, 16),  # few neighbors: examine all k(n-k)
        (5, 1005, 250),  # 1.25% of 5000 is below the minimum
        (20, 3000, 745),  # 1.25% of 59600
    ],
)
def test_default_maxneighbor(k: int, n: int, expected: int) -> None:
    assert Clarans(n_clusters=k)._resolve_maxneighbor(n) == expected


def test_random_neighbor_is_never_a_medoid() -> None:
    model = Clarans(n_clusters=3)
    rng = np.random.default_rng(0)

    for _ in range(200):
        position, candidate = model._random_neighbor([0, 1, 2], 5, rng)

        assert position in {0, 1, 2}
        assert candidate in {3, 4}


@pytest.mark.parametrize(("k", "numlocal"), [(0, 2), (len(DATA), 2), (3, 0)])
def test_fit_rejects_invalid_parameters(k: int, numlocal: int) -> None:
    with pytest.raises(ValueError):
        Clarans(n_clusters=k, numlocal=numlocal).fit(DATA)


@pytest.mark.parametrize("seed", range(5))
def test_fit_finds_global_optimum_on_small_data(seed: int) -> None:
    optimum = min(assign(DATA, list(medoids), euclidean).cost for medoids in combinations(range(len(DATA)), 3))

    model = Clarans(n_clusters=3, seed=seed).fit(DATA)

    assert model.cost_ == pytest.approx(optimum)


def test_fit_results_are_consistent() -> None:
    model = Clarans(n_clusters=3, seed=1).fit(DATA)
    expected = assign(DATA, model.medoid_indices_.tolist(), euclidean)

    assert len(set(model.medoid_indices_.tolist())) == 3
    assert model.labels_.tolist() == expected.nearest.tolist()
    assert model.cost_ == pytest.approx(expected.cost)


def test_fit_is_reproducible_with_seed() -> None:
    first = Clarans(n_clusters=3, maxneighbor=5, seed=7).fit(DATA)
    second = Clarans(n_clusters=3, maxneighbor=5, seed=7).fit(DATA)

    assert first.medoid_indices_.tolist() == second.medoid_indices_.tolist()
