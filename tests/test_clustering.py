import numpy as np
import pytest

from clarans.clustering import assign, swap_cost
from clarans.distance import Metric, euclidean, manhattan

DATA = np.array([[0.0], [1.0], [10.0], [12.0]])


@pytest.mark.parametrize(
    ("medoids", "nearest", "nearest_distance", "second_distance", "cost"),
    [
        ([0, 2], [0, 0, 1, 1], [0, 1, 0, 2], [10, 9, 10, 12], 3),
        ([2, 0], [1, 1, 0, 0], [0, 1, 0, 2], [10, 9, 10, 12], 3),
        ([0, 2, 3], [0, 0, 1, 2], [0, 1, 0, 0], [10, 9, 2, 2], 1),
        ([0], [0, 0, 0, 0], [0, 1, 10, 12], [np.inf] * 4, 23),
    ],
)
def test_assign(
    medoids: list[int],
    nearest: list[int],
    nearest_distance: list[float],
    second_distance: list[float],
    cost: float,
) -> None:
    result = assign(DATA, medoids, euclidean)

    assert result.nearest.tolist() == nearest
    assert result.nearest_distance.tolist() == nearest_distance
    assert result.second_distance.tolist() == second_distance
    assert result.cost == cost


@pytest.mark.parametrize("metric", [euclidean, manhattan])
@pytest.mark.parametrize("k", [1, 2, 5])
def test_swap_cost_matches_full_recomputation(metric: Metric, k: int) -> None:
    rng = np.random.default_rng(seed=k)
    data = rng.random((40, 3))

    for _ in range(50):
        chosen = rng.choice(len(data), size=k + 1, replace=False).tolist()
        medoids, candidate = chosen[:k], chosen[k]
        position = int(rng.integers(k))
        swapped = medoids.copy()
        swapped[position] = candidate
        before = assign(data, medoids, metric)

        difference = swap_cost(before, position, metric(data, data[candidate]))

        assert difference == pytest.approx(assign(data, swapped, metric).cost - before.cost)
