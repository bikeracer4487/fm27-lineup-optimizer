"""Study 51 (real forwards in the forward slots): fits the lab's results on the app's rating, with one slope for the
striker slots and one for the other forward slots and a constant for each saved match.

    python3 fit51.py <the folder `lab-scoring study51` wrote>

A ratio near 1 between the two slopes means the rating needs no weight by kind of slot. The slopes are given for a
rating point and for an attribute point (the change in rating over what one level on every attribute is worth to the
slot's own man), and by the number of strikers in the tactic.
"""
import sys
import numpy as np


def fit(rows, y, columns):
    """Least squares within each match; returns the slopes and their covariance."""
    match = rows[:, 0].astype(int)
    X = rows[:, columns].copy()
    Y = y.copy()
    for m in np.unique(match):
        pick = match == m
        X[pick] -= X[pick].mean(axis=0)
        Y[pick] -= Y[pick].mean()
    inverse = np.linalg.inv(X.T @ X)
    slopes = inverse @ X.T @ Y
    residual = Y - X @ slopes
    degrees = len(Y) - len(np.unique(match)) - len(columns)
    return slopes, inverse * (residual @ residual) / degrees


def report(title, rows, names):
    print(f"\n{title} ({len(rows)} configurations)")
    for label, striker, other in (("a rating point", 6, [7, 8]), ("an attribute point", 9, [10, 11])):
        data = np.column_stack([rows[:, 0], rows[:, striker], rows[:, other].sum(axis=1)])
        for outcome, y in names:
            if not data[:, 2].any():
                # A tactic with no forward slot but the strikers' has only their slope.
                slopes, cov = fit(data, y(rows), [1])
                print(f"  {outcome} for {label}: striker slots {slopes[0]:+.5f} (SE {np.sqrt(cov[0, 0]):.5f}); no other forward slot")
                continue
            slopes, cov = fit(data, y(rows), [1, 2])
            se = np.sqrt(np.diag(cov))
            ratio = slopes[0] / slopes[1]
            # The delta method for a ratio of two fitted slopes.
            g = np.array([1 / slopes[1], -slopes[0] / slopes[1] ** 2])
            ratio_se = float(np.sqrt(g @ cov @ g))
            difference = slopes[0] - slopes[1]
            difference_se = float(np.sqrt(cov[0, 0] + cov[1, 1] - 2 * cov[0, 1]))
            print(f"  {outcome} for {label}: striker slots {slopes[0]:+.5f} (SE {se[0]:.5f}), the other forward slots "
                  f"{slopes[1]:+.5f} (SE {se[1]:.5f}); striker / others {ratio:.2f} (SE {ratio_se:.2f}); "
                  f"difference t {difference / difference_se:+.1f}")


def main():
    folder = sys.argv[1]
    rows = np.loadtxt(folder + "/rows.csv", delimiter=",", skiprows=1)
    names = [("expected points a game", lambda r: r[:, 2]), ("real points a game", lambda r: 3.0 * (r[:, 4] > r[:, 5]) + 1.0 * (r[:, 4] == r[:, 5]))]
    report("All saved matches", rows, names)
    for strikers in sorted(set(rows[:, 1].astype(int))):
        report(f"Tactics with {strikers} striker slot(s)", rows[rows[:, 1] == strikers], names)
    # Wide and centre apart, in attribute points.
    mixed = rows[rows[:, 1] < 3]
    data = mixed[:, [0, 9, 10, 11]]
    slopes, cov = fit(data, mixed[:, 2], [1, 2, 3])
    se = np.sqrt(np.diag(cov))
    print(f"\nTactics with one or two striker slots, expected points a game for an attribute point: striker {slopes[0]:+.5f} (SE {se[0]:.5f}), wide "
          f"{slopes[1]:+.5f} (SE {se[1]:.5f}), attacking midfield centre {slopes[2]:+.5f} (SE {se[2]:.5f})")


if __name__ == "__main__":
    main()
