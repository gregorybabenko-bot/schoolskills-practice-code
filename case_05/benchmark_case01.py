"""Замер времени работы функции кейса 1 (для аналитического обзора, кейс 5)."""
import os, platform, random, sys, timeit
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "case_01"))
from neg_sum import sum_negatives_between_extremes as f

random.seed(1)
print(f"Python {platform.python_version()}, {platform.system()} {platform.machine()}")
for n in (1_000, 100_000, 1_000_000):
    a = [random.randint(-1000, 1000) for _ in range(n)]
    t = min(timeit.repeat(lambda: f(a), number=5, repeat=3)) / 5
    print(f"N = {n:>9,}: {t * 1000:8.3f} мс")
