# Макеты зданий и трамвая

Ветка [audit/landmarks-brush](https://github.com/mverestnikov/petersburg-1913/tree/10907992389dd18257b40fb3d02f0bfccaf92122) дала четыре модели для сравнения. Все четыре импортированы в отдельном проекте Godot 4.7.2. Эти файлы расположены за пределами игрового проекта.

| Макет | Что можно проверить |
| --- | --- |
| [Биржа](models/bourse_blockout.glb) | Силуэт портика и лестницы. Боковые стены упрощены. [Фото Биржи](https://russiainphoto.ru/photos/224651/) |
| [Адмиралтейство](models/admiralty_blockout.glb) | Отверстие под башней. На оси модели луч на высоте 1,5 м проходит, на 10 м попадает в башню. Проверка не оценивает ширину для проезда. |
| [Трамвай Brush](models/brush_two_axle_tram_blockout.glb) | Двухосный кузов, площадки и контактный шест. Ходовая часть статична. [Музейная реплика](https://getmuseum.ru/ekspoziciya/6) |
| [Зимний дворец](models/winter_palace_1913_redwall_production.glb) | Вариант окраски стен. В Blender 4.3.2 для второго материала отобрано 5 759 из 18 656 граней. Геометрия упрощённая, расположение и число окон не подтверждены. |

| Биржа | Адмиралтейство |
| --- | --- |
| ![Биржа](renders/bourse_blockout_street.png) | ![Башня](renders/admiralty_blockout_street.png) |
| **Brush** | **Зимний дворец** |
| ![Трамвай](renders/brush_two_axle_tram_blockout_street.png) | ![Дворец](renders/winter_production_threequarter_minus_y.png) |

Первые три макета выполнены в проекте. Зимний дворец основан на [Winter Palace, Mint](https://mint.gg/free-3d-models/winter-palace), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). [Исходный GLB](../strelka-nevsky/sources/winter-palace-mint.glb) сохранён. Для наружных вертикальных граней изменён оттенок зелёных участков копии текстуры. Промежуточные варианты остались в исходной ветке.

Воспроизведение из корня репозитория в чистом рабочем каталоге перезаписывает файлы в `models/`.

```sh
blender -b --factory-startup --python-exit-code 1 --python tools/build_audit_assets.py
blender -b --factory-startup --python-exit-code 1 --python tools/test_admiralty_passage.py
blender -b --factory-startup --python-exit-code 1 --python tools/derive_winter_redwall_production.py
```
