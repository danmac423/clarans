"""Distance metrics used by CLARANS."""

from collections.abc import Callable

import numpy as np

type Metric = Callable[[np.ndarray, np.ndarray], np.ndarray]


def euclidean(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Compute Euclidean distances between the objects in `a` and one or more points in `b`.

    The inputs are broadcast against each other and the last axis (attributes) is reduced.

    Args:
        a: Array of shape (n, d) with one object per row.
        b: A single point of shape (d,), or k points of shape (k, 1, d).

    Returns:
        Array of shape (n,) for a single point, or (k, n) for k points,
        where element [i, j] is the distance between point i of `b` and object j of `a`.
    """
    return np.linalg.norm(a - b, axis=-1)


def manhattan(a: np.ndarray, b: np.ndarray) -> np.ndarray:
    """Compute Manhattan distances between the objects in `a` and one or more points in `b`.

    The inputs are broadcast against each other and the last axis (attributes) is reduced.

    Args:
        a: Array of shape (n, d) with one object per row.
        b: A single point of shape (d,), or k points of shape (k, 1, d).

    Returns:
        Array of shape (n,) for a single point, or (k, n) for k points,
        where element [i, j] is the distance between point i of `b` and object j of `a`.
    """
    return np.abs(a - b).sum(axis=-1)
