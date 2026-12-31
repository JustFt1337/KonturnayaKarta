# Karta

Рабочее ядро находится в [stage2_core.luau](stage2_core.luau). Загрузчик [stage1_loader.luau](stage1_loader.luau) передаёт ему данные при запуске. Для обычных изменений игровой логики достаточно упаковать Stage 2.

## Локальная проверка Stage 2

Из корня проекта с Python 3.12+ и Luau CLI в PATH выполните команду ниже. При повторном запуске выберите новую выходную папку.

```sh
python tools/build_pipeline/pack_release.py --input stage2_core.luau --stage 2 --out-dir build_out/check-stage2
```

Команда проверяет компиляцию и готовит локальную копию. Содержимое `build_out/`, включая ключи и подготовленный код, не публикуйте. Подробности есть в [инструкции по сборке](tools/build_pipeline/README.md).

> **Важно.** Запуск `build_stages.py` без параметров перезаписывает оба файла стадий. Для сравнения используйте `--output-dir build_out/compare`. Проверка `--check` и тест совпадения с генератором выявят расхождение после прямых правок ядра.

Файл [release](release) нужен для извлечения каталогов, генерации стадий и старых проверок. Пакет с `--input release` не включает правки, сделанные только в `stage2_core.luau`.

## Исходники и тесты

- [KartaUI](KartaUI) содержит интерфейс и [модули загрузчика](KartaUI/account). Команда `python KartaUI/build_preview.py` восстанавливает локальные сборки Boost.
- [KartaConfig](KartaConfig) проверяет данные. [KartaCore](KartaCore) содержит модули ядра и тесты.
- [tests/loader_e2e.py](tests/loader_e2e.py) проверяет передачу Stage 2 на локальном сервере. Тесты упаковщика находятся в [tools/build_pipeline/tests](tools/build_pipeline/tests).

## Референсы

- [Atlas 1.0](DeobfAttempt/atlas%20super%20old%20build.lua)
- [Atlas 1.2 R6](DeobfAttempt/rewrite/atlas_v1.2_rewrite_review_r6.lua.txt)
- [Sable 6.1](DeobfAttempt/sable_reference.luau)
