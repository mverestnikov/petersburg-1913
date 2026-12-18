# Петербург 1913

В основной сцене `game/scenes/main.tscn` персонаж начинает прогулку у Дома Зингера. На участке 500 × 500 м с 98 зданиями можно пересечь Невский, подняться к Казанскому собору и пройти через дворы. Золотая отметка на карте показывает положение игрока.

[Снимки, проверка маршрутов и ограничения](docs/playable/README.md) · [Генератор города и свободная камера](city/README.md)

## Управление

- WASD или стрелки — движение относительно камеры, Shift — бег.
- Q/E или движение мыши с зажатой правой кнопкой — поворот. Колесо или клавиши минуса и равенства — масштаб.
- На сенсорном экране движение задаётся слева, поворот — жестом справа.

## Сборка

GitHub Actions устанавливает Python 3.12, Shapely 2.2.0, Godot 4.7.2 и шаблоны экспорта. `tools/verify.sh` запускает `city/generate.py` и `city/playable.py`, собирает ресурсы в `game/district`, проверяет сцены и экспортирует одно­поточную сборку Web Compatibility. Для кадров после экспорта используется `tools/game_views.py` с Playwright.

Старая сцена с заданием, трамваем и прохожими сохранена в `game/scenes/prototype.tscn`. В новом районе этих механик пока нет.

## Распространение

Workflow Web создаёт артефакт petersburg-web. Для публикации выберите GitHub Actions в Settings → Pages, задайте Actions variable `PUBLISH_PAGES=true` и разрешите Pages и OIDC для workflow. Запустите его на основной ветке. Ссылка появится в deployment github-pages. Откройте её в браузере компьютера или Safari на iPad в альбомной ориентации. Без публикации можно раздать build в доверенной локальной сети командой `python3 -m http.server 8000 --directory build` и открыть на планшете адрес компьютера с портом 8000.


[Библиотека 3D-ассетов и материалов](docs/asset-library/index.md) · [Казанский собор и Дом Зингера](docs/asset-library/landmarks.md) · [Asset Showcase](docs/asset-library/README.md)
[Итерация 3, камера и замеры](docs/render/README.md) · [Итерация 2 и скриншоты](docs/city-assets/README.md) · [Отчёт, ограничения и устройство проекта](docs/report.md) · [Спецификации](openspec/changes/initial-playable-prototype)
