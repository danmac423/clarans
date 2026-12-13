import numpy as np
import pytest

from clarans.distance import Metric, euclidean, manhattan

DATA = np.array([[0.0, 0.0], [3.0, 4.0], [-1.0, 1.0]])


@pytest.mark.parametrize(
    ("metric", "expected"),
    [
        (euclidean, [0.0, 5.0, np.sqrt(2)]),
        (manhattan, [0.0, 7.0, 2.0]),
    ],
)
def test_distances_to_single_point(metric: Metric, expected: list[float]) -> None:
    result = metric(DATA, np.array([0.0, 0.0]))

    assert result.shape == (3,)
    assert result == pytest.approx(expected)


@pytest.mark.parametrize("metric", [euclidean, manhattan])
def test_distances_to_many_points_match_single_calls(metric: Metric) -> None:
    points = DATA[[0, 1]]

    result = metric(DATA, points[:, None, :])

    assert result.shape == (2, 3)
    assert result == pytest.approx(np.stack([metric(DATA, point) for point in points]))
