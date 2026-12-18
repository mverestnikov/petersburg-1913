# Невский проспект · ключевые здания

[Каталог готовых ресурсов](index.md) · [Данные кандидатов](candidates.json)

## Казанский собор

Обе работы — современная фотограмметрия Dmitrii (@pankow), по 100 000 граней. В Sketchfab API указаны isDownloadable=true и [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Официальная загрузка без входа вернула HTTP 401 для обеих моделей. Вторую версию передал пользователь, первая остаётся кандидатом.

| Карточка для скачивания | Исходный материал по описанию автора | Идентификатор для импорта |
|---|---|---|
| [Kazanskiy Kafedralniy Sobor, SPB](https://sketchfab.com/3d-models/kazanskiy-kafedralniy-sobor-spb-f63be236646745ccbaf657ba5e599a79) | Видео с дрона на YouTube | kazan_cathedral_01 |
| [Kazanskiy Kafedralniy Sobor #2, SPB](https://sketchfab.com/3d-models/kazanskiy-kafedralniy-sobor-2-spb-b608d693abd44c02aa6bb32a9b29a497) | 120 кадров с дрона и 200 фотографий Flickr | kazan_cathedral_02 |

### Версия 2 в Godot

[Готовый GLB](../../game/assets/library/architecture/kazan_cathedral_02/kazan_cathedral_02.glb) · [Исходный GLB 1K](originals/kazan_cathedral_02.glb)

![Казанский собор в Asset Showcase](kazan_cathedral_02.jpg)

Атрибуция для игры и распространения — [Kazanskiy Kafedralniy Sobor #2, SPB](https://sketchfab.com/3d-models/kazanskiy-kafedralniy-sobor-2-spb-b608d693abd44c02aa6bb32a9b29a497), [Dmitrii (@pankow)](https://sketchfab.com/pankow), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Изменения — обрезка кварталов и площади, перенос начала координат под купол, поворот и масштабирование. Сохранить атрибуцию и описание изменений в титрах при использовании.

32 086 треугольников. Колоннада обращена к +Z в Godot. Высота до вершины от принятого уровня земли около 71 м, масштаб оценочный. Подходит для дальнего плана и как ориентир. Материал unlit с запечённым светом, одна карта 1024 × 1024. Вблизи видны искажения колонн, неровные края земли и фрагменты машин справа. Для 1913 года требуется закрыть края собственным покрытием и проверить силуэт. Коллизий нет.

Пересборка из корня проекта через `blender -b --python-exit-code 1 -P tools/assets/kazan.py`, затем импорт и capture по [инструкции](README.md). При изменении геометрии обновить метрики в tools/assets/landmarks.json.

## Дом компании «Зингер» · Невский, 28

[Piter3D на Sketchfab](https://sketchfab.com/3d-models/house-of-the-singer-company-0e4afd578af748ceb5844c4d12a76b49) показывает 1 257 374 грани. Загрузка отключена. Автор указывает [OBJ на своём сайте](https://piter3d.ru/zdanija/dom-kompanii-zinger.html). На сайте предлагается платная модель без текстур, поэтому она исключена. Для будущей проверки использовать имя singer_house. Не путать с одноимённым зданием в Нью-Йорке.

## Размещение после загрузки

Проверка ZIP в Python 3.11+ выполняется командой `python3 tools/assets/stage_archive.py путь/к/архиву.zip`. Файлы распаковываются в build/review по SHA-256, вне Git. После проверки лицензии и импорта подготовленные здания размещаются в game/assets/library/architecture по идентификаторам из этого раздела. Добавить запись в manifest.json, снимок Godot и сведения о преобразованиях.
