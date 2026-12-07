"""Кейс-задача № 2. Демонстрация методов базового и производного классов."""


class User:
    """Базовый класс: пользователь платформы SchoolSkills.pro."""

    def __init__(self, name):
        if not isinstance(name, str) or not name.strip():
            raise ValueError("Имя пользователя не может быть пустым")
        self.name = name.strip()

    def get_info(self):
        return f"Пользователь: {self.name}"


class Student(User):
    """Производный класс: ученик. Наследует name, переопределяет get_info()."""

    def __init__(self, name, grade):
        super().__init__(name)
        if isinstance(grade, bool) or not isinstance(grade, int) or not 1 <= grade <= 11:
            raise ValueError("Класс должен быть целым числом от 1 до 11")
        self.grade = grade

    def get_info(self):  # переопределение метода базового класса
        return f"{super().get_info()}, ученик {self.grade} класса"


def main():
    users = [User("Анна"), Student("Иван", 7)]
    for u in users:  # полиморфный вызов одного и того же метода
        print(type(u).__name__, "->", u.get_info())
    try:
        Student("", 5)
    except ValueError as e:
        print("Некорректные данные:", e)


if __name__ == "__main__":
    main()
