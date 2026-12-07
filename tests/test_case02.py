import os, sys, unittest
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "case_02"))
from users import User, Student


class TestCase02(unittest.TestCase):
    def test_create_user(self):
        self.assertEqual(User("Анна").name, "Анна")

    def test_base_method(self):
        self.assertEqual(User("Анна").get_info(), "Пользователь: Анна")

    def test_inheritance(self):
        s = Student("Иван", 7)
        self.assertIsInstance(s, User)
        self.assertTrue(issubclass(Student, User))
        self.assertEqual(s.name, "Иван")  # атрибут унаследован

    def test_override(self):
        self.assertIsNot(Student.get_info, User.get_info)
        self.assertEqual(Student("Иван", 7).get_info(), "Пользователь: Иван, ученик 7 класса")

    def test_polymorphism(self):
        out = [u.get_info() for u in (User("А"), Student("Б", 1))]
        self.assertEqual(out, ["Пользователь: А", "Пользователь: Б, ученик 1 класса"])

    def test_invalid_name(self):
        for bad in ("", "   ", None):
            with self.assertRaises(ValueError):
                User(bad)

    def test_invalid_grade(self):
        for bad in (0, 12, "7", True, 7.0):
            with self.assertRaises(ValueError):
                Student("Иван", bad)


if __name__ == "__main__":
    unittest.main(verbosity=2)
