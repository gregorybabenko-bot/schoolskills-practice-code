"""Кейс-задача № 1.

Дан одномерный массив A размерности N. Найти сумму отрицательных элементов,
расположенных между максимальным и минимальным элементами.

Принятые правила (условие их не определяет):
1. «Между» — строго между: сами экстремумы в сумму не входят.
2. При повторах берётся ПЕРВОЕ вхождение максимума и ПЕРВОЕ вхождение минимума.
3. Порядок экстремумов не важен: max может стоять до min или после него.
4. Пустой массив и значения nan/inf — ошибка ввода (ValueError): экстремумы не определены.
5. Один элемент или все элементы равны — между экстремумами нет элементов, сумма 0.
"""

import math


def sum_negatives_between_extremes(a):
    if len(a) == 0:
        raise ValueError("Массив пуст: максимальный и минимальный элементы не определены")
    if not all(math.isfinite(x) for x in a):
        raise ValueError("Допустимы только конечные числа (nan и inf не допускаются)")
    i_max = a.index(max(a))
    i_min = a.index(min(a))
    left, right = min(i_max, i_min), max(i_max, i_min)
    return sum(x for x in a[left + 1:right] if x < 0)


def main():
    text = input("Введите элементы массива через пробел: ")
    try:
        a = [float(x) for x in text.split()]
        print("Сумма отрицательных элементов между max и min:",
              sum_negatives_between_extremes(a))
    except ValueError as e:
        print("Ошибка:", e)


if __name__ == "__main__":
    main()
