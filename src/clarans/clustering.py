from collections.abc import Sequence
from dataclasses import dataclass
from typing import Self

import numpy as np

from clarans.distance import Metric, euclidean


@dataclass(frozen=True)
class Assignment:
    """Per-object state for one set of k medoids."""

    nearest: np.ndarray  # (n,) position 0..k-1 of the nearest medoid
    nearest_distance: np.ndarray  # (n,)
    second_distance: np.ndarray  # (n,) infinity when k == 1

    @property
    def cost(self) -> float:
        return float(self.nearest_distance.sum())


def assign(data: np.ndarray, medoids: Sequence[int], metric: Metric) -> Assignment:
    """Assign every object to its nearest medoid.

    Args:
        data: Array of shape (n, d) with one object per row.
        medoids: List of k row indices of `data` that are the current medoids.
        metric: Distance function, called once to get the (k, n) distances from the medoids to all objects.

    Returns:
        Assignment with three arrays of shape (n,): the position in `medoids` (not the row index) of the
        nearest medoid, the distance to it and the distance to the second nearest medoid
        (infinity when k == 1).
    """
    # data: (n, d)
    # data[medoids]: (k, d), with the new axis (k, 1, d), broadcast against data to (k, n, d)
    distances = metric(data, data[medoids][:, None, :])  # (k, n): distances[i, j] = d(medoid i, object j)

    # axis=0 reduces over the k medoids, so every result below is (n,)
    return Assignment(
        nearest=distances.argmin(axis=0),
        nearest_distance=distances.min(axis=0),
        second_distance=np.partition(distances, kth=1, axis=0)[1] if len(medoids) > 1 else np.full(len(data), np.inf),
    )


def swap_cost(assignment: Assignment, medoid_position: int, candidate_distances: np.ndarray) -> float:
    """Compute the cost differential TC_mp of replacing one medoid with a candidate object.

    Args:
        assignment: State of the current medoids, before the swap.
        medoid_position: Position 0..k-1 (not the row index) of the medoid being removed.
        candidate_distances: Array of shape (n,) with the distances from the candidate to all objects.

    Returns:
        Cost after the swap minus cost before it. A negative value means the swap improves the clustering.
    """
    # Notation from Ng & Han (2002), section 2.2:
    #   O_m   - medoid being removed, O_p - candidate replacing it, O_j - any object,
    #   O_j,2 - nearest medoid of O_j other than O_m,
    #   C_jmp - change of the distance of O_j caused by the swap, TC_mp = sum over j of C_jmp (eq. 5).

    # True for objects in the cluster of O_m (cases 1 and 2), False for the others (cases 3 and 4).
    loses_medoid = assignment.nearest == medoid_position

    # Distance to the best medoid that stays: d(O_j, O_j,2) in all four cases. For objects outside
    # the cluster of O_m, O_j,2 is simply their current nearest medoid.
    remaining = np.where(loses_medoid, assignment.second_distance, assignment.nearest_distance)

    # O_j goes either to O_p or stays with O_j,2, whichever is closer.
    new_distance = np.minimum(candidate_distances, remaining)

    # C_jmp = new distance - old distance, which gives:
    #   case 1 (eq. 1): d(O_j, O_j,2) - d(O_j, O_m)
    #   case 2 (eq. 2): d(O_j, O_p)   - d(O_j, O_m)
    #   case 3 (eq. 3): 0
    #   case 4 (eq. 4): d(O_j, O_p)   - d(O_j, O_j,2)
    # The sum also covers O_m and O_p themselves, so TC_mp equals the exact change of the total cost.
    return float((new_distance - assignment.nearest_distance).sum())


class Clarans:
    """k-medoid clustering with CLARANS (Ng & Han, 2002).

    A node of the search graph is a set of k medoids and its neighbors differ from it in one medoid.
    The algorithm examines random neighbors, moves to cheaper ones until it reaches a local minimum and
    keeps the best of `numlocal` such minima. The cost of a node is the sum of the distances from all
    objects to their nearest medoid. The result is not guaranteed to be the global optimum.

    Args:
        n_clusters: Number of clusters k.
        numlocal: Number of local minima to find.
        maxneighbor: Number of consecutive neighbors without improvement that makes a node a local minimum.
            If None, it is derived from the data size as in section 3.3.2.
        metric: Distance function, `euclidean` by default.
        seed: Seed of the random number generator. Set it to get reproducible results.

    Attributes:
        maxneighbor_: Value of `maxneighbor` used by the last `fit`.
        medoid_indices_: Array of shape (k,) with the row indices of the medoids.
        labels_: Array of shape (n,) with the cluster of each object, a position 0..k-1 in `medoid_indices_`.
        cost_: Cost of the best node found.

    The attributes exist only after `fit` has been called.
    """

    def __init__(
        self,
        n_clusters: int,
        numlocal: int = 2,
        maxneighbor: int | None = None,
        metric: Metric = euclidean,
        seed: int | None = None,
    ):
        """Configure the algorithm.

        Raises:
            ValueError: If `n_clusters`, `numlocal` or a given `maxneighbor` is smaller than 1.
        """
        if n_clusters < 1:
            raise ValueError(f"n_clusters must be at least 1, got {n_clusters}")
        if numlocal < 1:
            raise ValueError(f"numlocal must be at least 1, got {numlocal}")
        if maxneighbor is not None and maxneighbor < 1:
            raise ValueError(f"maxneighbor must be at least 1, got {maxneighbor}")

        self.n_clusters = n_clusters
        self.numlocal = numlocal
        self.maxneighbor = maxneighbor
        self.metric = metric
        self.seed = seed

        self.maxneighbor_: int
        self.medoid_indices_: np.ndarray
        self.labels_: np.ndarray
        self.cost_: float

    def fit(self, data: np.ndarray) -> Self:
        """Cluster `data` by finding `numlocal` local minima and keeping the cheapest one.

        Args:
            data: Array of shape (n, d) with one object per row.

        Returns:
            self, with `medoid_indices_` (k,), `labels_` (n,), `cost_` and `maxneighbor_` set.

        Raises:
            ValueError: If `n_clusters` is not smaller than the number of objects n.
        """
        n = len(data)
        if self.n_clusters >= n:
            raise ValueError(f"n_clusters must be smaller than {n}, got {self.n_clusters}")

        self.maxneighbor_ = self._resolve_maxneighbor(n)
        rng = np.random.default_rng(self.seed)

        self.cost_ = np.inf

        for _ in range(self.numlocal):
            medoids, assignment = self._search_local(data, rng)
            if assignment.cost < self.cost_:
                self.cost_ = assignment.cost
                self.medoid_indices_ = np.array(medoids)
                self.labels_ = assignment.nearest

        return self

    def _resolve_maxneighbor(self, n: int) -> int:
        """Determine how many consecutive neighbors without improvement make a node a local minimum.

        A value given by the user is returned unchanged. Otherwise the formula from section 3.3.2 is used
        with p = 1.25% and minmaxneighbor = 250, based on the k(n-k) neighbors of a node: all of them if
        there are at most 250, else the larger of p% of them and 250.

        Args:
            n: Number of objects in the data set.

        Returns:
            The value of `maxneighbor` to use for this data set.
        """
        if self.maxneighbor is not None:
            return self.maxneighbor

        neighbors = self.n_clusters * (n - self.n_clusters)

        if neighbors < 250:
            return neighbors

        return max(int(0.0125 * neighbors), 250)

    def _random_neighbor(self, medoids: Sequence[int], n: int, rng: np.random.Generator) -> tuple[int, int]:
        """Draw a random neighbor of a node, which differs from it in exactly one medoid.

        Args:
            medoids: List of k row indices that are the current medoids. It is not modified.
            n: Number of objects in the data set, larger than k.
            rng: Random number generator.

        Returns:
            Position 0..k-1 in `medoids` of the medoid to remove and the row index of the non-medoid
            replacing it.
        """
        position = int(rng.integers(0, len(medoids)))
        candidate = int(rng.integers(0, n))
        while candidate in medoids:
            candidate = int(rng.integers(0, n))

        return position, candidate

    def _search_local(self, data: np.ndarray, rng: np.random.Generator) -> tuple[list[int], Assignment]:
        """Walk from a random node to a local minimum (steps 2-6 of section 3.2).

        Random neighbors of the current node are examined one by one. A neighbor with a lower cost becomes
        the current node and the counter of failed attempts is reset. The node is declared a local minimum
        after `maxneighbor_` consecutive neighbors without improvement. Neighbors are drawn with
        replacement, so some of them may never be examined.

        Args:
            data: Array of shape (n, d) with one object per row.
            rng: Random number generator used for the starting node and the neighbors.

        Returns:
            The k medoid row indices of the local minimum and their assignment.

        Note:
            `maxneighbor_` must be set before the call, which `fit` does.
        """
        n = len(data)
        medoids: list[int] = rng.choice(n, self.n_clusters, replace=False).tolist()
        current = assign(data, medoids, self.metric)
        j = 0
        while j < self.maxneighbor_:
            position, candidate = self._random_neighbor(medoids, n, rng)
            distances = self.metric(data, data[candidate])
            cost = swap_cost(current, position, distances)

            if cost < -1e-9:
                medoids[position] = candidate
                current = assign(data, medoids, self.metric)
                j = 0
            else:
                j += 1

        return medoids, current
