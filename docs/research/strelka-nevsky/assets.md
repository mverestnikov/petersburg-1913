# Ресурсы, авторство и статус

Файлы не входят в сборку. Не индексировать архив как часть Godot, не импортировать все подряд. Первоисточник и требуемые кредиты сохранять и в производных моделях.

| Файл | Происхождение и условия | Что проверено / как использовать |
| --- | --- | --- |
| `sources/palace-bridge/palace-bridge.zip.part-01…05` | [Palace Bridge (Дворцовый мост)](https://sketchfab.com/3d-models/palace-bridge-828d4d9c6a294b019b452c6694212033) by [YuriSnitko](https://sketchfab.com/YuriSnitko), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). Оригинальный архив без изменений, только поделен для передачи. [Оригинальный текст лицензии](sources/palace-bridge/license.txt). | glTF 2.0: 51 меш, 6 материалов, 1 072 612 треугольников в файле (каталог показывает 581,7 тыс.). BIN локальный, без текстур и анимаций. Открывался в отдельном Godot 4.8. Только исходник для облегчения и исторической адаптации. Указывать автора, источник, лицензию и изменения при адаптации. |
| [winter-palace-mint.glb](sources/winter-palace-mint.glb) | [Mint](https://mint.gg/free-3d-models/winter-palace), [CC0](https://creativecommons.org/publicdomain/zero/1.0/). | 18 656 треугольников; импорт в отдельном Godot успешен. Стилизация с зеленым фасадом, только временный дальний объем. Исправить план и фасад, заменить цвет, не использовать для близкого вида как реконструкцию. |
| [lobanov-rostovsky.glb](sources/lobanov-rostovsky.glb) | [ImmersiveMap / Artem Bobkin](https://immersivemap.dev/models/19142/9527/dom-lobanova-rostovskogo/), [CC0](https://creativecommons.org/publicdomain/zero/1.0/); контур © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), ODbL. [Исходный объект OSM](https://www.openstreetmap.org/relation/3077276). | Импорт в отдельном Godot успешен. Форма для окружения; адрес Вознесенский, 1 за пределами прямой оси маршрута. Современная модель, не справка о 1913. |
| [bell-cc0.mp3](sources/bell-cc0.mp3) | [BigSoundBank: Bell 1 O'clock](https://bigsoundbank.com/bell-1-o-clock-s3446.html), CC0. | Прослушанная и принятая версия, около 7,4 сек. Колокол записан во Франции, использовать как звуковой материал, не петербургская полевая запись. |
| [plaza-cc0.mp3](sources/plaza-cc0.mp3) | [BigSoundBank: Pedestrian plaza #2](https://bigsoundbank.com/pedestrian-plaza-2-s0602.html), CC0. | Прослушанная и принятая версия, около 65,1 сек. Не проверен в игровом миксе; перед интеграцией оценить современно звучащие детали и стык цикла. |
| [makehuman-female-suit-candidate.zip](sources/makehuman-female-suit-candidate.zip) | Из [MakeHuman Suits 01](https://www.makehumancommunity.org/assets/assetpacks/suits01.html), выбранный комплект MRT, CC0 по заголовку MHCLO. | Не весь пакет: только `toigo_female_double-breasted_suit` с OBJ, MHCLO, материалом и текстурами. Архив проверен, геометрия открывалась отдельно. Исторический силуэт, посадку и деформации игрового рига еще проверить. |

## Как получить исходный мост

Из корня репозитория (Unix/macOS/Linux). Выход вне проекта, исходные части остаются неизменными:

```sh
out="$(mktemp -d)"
cat docs/research/strelka-nevsky/sources/palace-bridge/palace-bridge.zip.part-* > "$out/palace-bridge.zip"
unzip -t "$out/palace-bridge.zip"
unzip "$out/palace-bridge.zip" -d "$out/model"
```

Контроль SHA-256 собранного ZIP (для остальных файлов см. [контрольные суммы](SHA256SUMS)): `b57fed39410514259e2cde15fcce116a91a141e451de7bc0a3784386936ab1b8`. Размер: 15 218 774 байт. Внутри только `scene.gltf`, `scene.bin`, `license.txt` (gltf и bin держать рядом).

## Остальные ресурсы: ссылки, не разрешение на встраивание

- **Биржа и Адмиралтейство**: [Биржа OSM R3084726](https://api.openstreetmap.org/api/0.6/relation/3084726/full), [Адмиралтейство OSM R2612859](https://api.openstreetmap.org/api/0.6/relation/2612859/full). Данные [© OpenStreetMap contributors, ODbL](https://www.openstreetmap.org/copyright); это объемная основа, не модель исторических фасадов. Не смешивать местную геометрию, производные данные и исходную базу без учета условий ODbL.
- **Стрелка целиком**: [модель Slawa_L](https://sketchfab.com/3d-models/15c40b18621641858116b3866d120326) только для визуальной сверки. Около 2 млн треугольников, свободное скачивание и права не подтверждены.
- **Экипаж**: [Poly Molly](https://polymolly.dev/model/horse-carriage) скачанный файл импортировался как 12 мешей, без скелета и анимации. Только для макета после удаления праздничного декора. Разрешение на использование в игре не разрешает выкладывать оригинальный GLB отдельно; поэтому только ссылка.
- **Одежда, движения, прочие кандидаты**: [передача](handoff.md). Одежда не утверждена на игровом риге, путь адаптации и приемка движения еще впереди.
- **Исключено**: шум воды не нужен; отклоненные звуки не добавлять. Платные и нелицензированные исходники не закупались и в пакет не входят.
