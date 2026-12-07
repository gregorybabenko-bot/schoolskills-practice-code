import os, subprocess, sys, unittest
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "case_01"))
from neg_sum import sum_negatives_between_extremes as f


class TestCase01(unittest.TestCase):
    def test_01_regular(self):          # max=9 (i=2), min=-7 (i=5): между ними -3, -1
        self.assertEqual(f([1, -2, 9, -3, -1, -7, 4]), -4)

    def test_02_max_before_min(self):
        self.assertEqual(f([10, -1, 3, -2, -5]), -3)

    def test_03_min_before_max(self):
        self.assertEqual(f([-9, -1, 2, -3, 8]), -4)

    def test_04_no_negatives_between(self):
        self.assertEqual(f([-5, 1, 2, 3, 7, -1]), 0)

    def test_05_adjacent_extremes(self):
        self.assertEqual(f([-3, -8, 6, -2]), 0)

    def test_06_single_element(self):
        self.assertEqual(f([-4]), 0)

    def test_07_empty_array(self):
        with self.assertRaises(ValueError):
            f([])

    def test_08_repeated_extremes_first_occurrence(self):
        # первые вхождения: max 5 (i=0), min -6 (i=3) -> между ними -1, -2
        self.assertEqual(f([5, -1, -2, -6, 5, -3, -6]), -3)

    def test_09_all_equal(self):
        self.assertEqual(f([-2, -2, -2]), 0)

    def test_10_negatives_at_edges(self):
        # min -10 на левом краю, max 7; -1 правее max в сумму не входит
        self.assertEqual(f([-10, -2, 3, -4, 7, -1]), -6)

    def test_11_float_values(self):
        self.assertAlmostEqual(f([2.5, -0.5, -1.25, -3.0]), -1.75)

    def test_15_nan_and_inf_rejected(self):
        for bad in ([1.0, float("nan"), -2.0], [float("inf"), -1.0], [1.0, -float("inf")]):
            with self.assertRaises(ValueError):
                f(bad)

    def run_cli(self, text):
        prog = os.path.join(os.path.dirname(__file__), "..", "case_01", "neg_sum.py")
        return subprocess.run([sys.executable, prog], input=text, capture_output=True,
                              text=True, encoding="utf-8").stdout

    def test_12_cli_valid_input(self):
        self.assertIn("-4.0", self.run_cli("1 -2 9 -3 -1 -7 4\n"))

    def test_13_cli_empty_input(self):
        self.assertIn("Ошибка: Массив пуст", self.run_cli("\n"))

    def test_14_cli_not_a_number(self):
        self.assertIn("Ошибка", self.run_cli("1 два 3\n"))


    def test_16_cli_nan(self):
        self.assertIn("Ошибка", self.run_cli("1 nan -2\n"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
