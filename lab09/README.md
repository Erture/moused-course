# Практическая работа № 9. Нормализация (вариант 1)

Исходное отношение: return_flat(return_id, order_id, customer_id, customer_city, reason_code, reason_name, product_id, category_name, return_date).

Допущение: return_id идентифицирует одну запись возврата одного товара. Методичка явно не задаёт эту зависимость; без неё ключ нельзя вывести только из перечисленных правил.

## Функциональные зависимости

- return_id → order_id, reason_code, product_id, return_date
- order_id → customer_id
- customer_id → customer_city
- reason_code → reason_name
- product_id → category_name

Замыкание {return_id}+ сначала включает order_id, reason_code, product_id, return_date, затем customer_id, reason_name, category_name и customer_city. Получены все атрибуты. Ключ минимален, поскольку состоит из одного атрибута. Частичных зависимостей нет; транзитивные зависимости перечислены выше.

## Аномалии

INSERT: нельзя добавить причину без записи возврата. UPDATE: переименование причины требует изменения всех соответствующих строк. DELETE: удаление последнего возврата с причиной уничтожает сведения о причине.

## Декомпозиция

1НФ: атомарные значения. 2НФ: частичных зависимостей нет. Для 3НФ выделяем customers по customer_id → customer_city, orders по order_id → customer_id, reasons по reason_code → reason_name, products по product_id → category_name. В returns остаются return_id, order_id, reason_code, product_id, return_date.

Каждое разбиение имеет общий атрибут, являющийся ключом выделенного отношения, поэтому соединение без потерь. Все зависимости сохранены локально. Все нетривиальные детерминанты являются ключами своих отношений, следовательно достигнута также НФБК при заданном наборе зависимостей.

SQL содержит пять синтетических возвратов и справочники. Повторяющиеся причины и категории хранятся один раз на соответствующий код причины или товара. PK обеспечивает UNIQUE и NOT NULL. Исходная схема Olist не изменяется.
