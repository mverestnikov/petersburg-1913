# Длинная юбка при ходьбе

Отдельный проект Godot для проверки посадки юбки и привязки обуви. Игровые сцены его не загружают. Историческая точность костюма для Петербурга 1913 года не проверена.

![Начало и середина шага спереди, середина шага сбоку и подол крупным планом](walk.png)

Снимки сделаны в Godot 4.7.2 Compatibility под Xvfb с программным рендерером Mesa llvmpipe. В начале и середине цикла пояс выступает за талию и пересекает запястья. Ниже подола видны обрывки сетки, верх и обувь без текстур. Перед использованием в игре нужны правка геометрии и проверка полного цикла. Браузер и аппаратное ускорение в этом опыте не проверялись.

## Повторить проверку

Из корня репозитория запустите в Bash с версией Godot из `.godot-version`. Последняя команда требует Xvfb и Mesa.

```sh
probe=$(mktemp -d)
cp docs/research/period-clothing/{project.godot,*.glb,*.gd,*.gd.uid} "$probe/"
godot --headless --editor --path "$probe" --import
godot --headless --path "$probe" --script res://probe.gd
xvfb-run -a env LIBGL_ALWAYS_SOFTWARE=1 godot --rendering-method gl_compatibility \
  --audio-driver Dummy --path "$probe" --script res://capture.gd
```

`probe.gd` проверяет перемещение четырёх узлов `BoneAttachment3D` на костях стоп и голеней между 0 и 0,583 с цикла `Walk` (1,167 с). Все четыре узла переместились. Примитивы для носков и голенищ служат только для диагностики. `capture.gd` сохраняет в `$probe/walk.png` саму модель без этих примитивов. Проверка движения не гарантирует отсутствия пересечений.

## Происхождение

- Готовая модель `female-long-skirt-rigged.glb` из `audit/period-clothing`, коммит `8da939dc61b536c97bae7c278b062b30abfea604`, SHA-256 `16a8de907098c9178de8db8a20fe7d673f97370b396b5651adb54ed710be171a`. Скрипты проверки адаптированы из той же ветки. Автоматической пересборки модели из OBJ нет.
- Тело, скелет и анимации из [2.glb](../../../game/assets/citizens/2.glb). [Источники и условия использования](../../citizens/SOURCES.md).
- Юбка MakeHuman, MRT (Margaret Toigo), CC0 по заголовку `clothes/toigo_long_full_skirt/skirt_full_long.obj` в [архиве из №24](../strelka-nevsky/sources/audit-round2/makehuman-dress-skirt-1k.zip). В модели пояс привязан к тазу. У юбки есть веса таза и обоих бёдер, у 11 320 из 11 684 вершин также левой голени. Симуляции ткани нет.
