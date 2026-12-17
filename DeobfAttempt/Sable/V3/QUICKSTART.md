# Быстрая проверка Sable V3

Команды выполняются из `DeobfAttempt/Sable` в POSIX-совместимой оболочке. Python 3.10+; замените `python` на `python3`, если так называется установленная команда. Для стандартных тестов и отчётов сторонние зависимости не нужны.

Если нужна сверка чистого снимка, выполните из корня репозитория после загрузки нужного коммита. `V3_REV` — полный SHA выбранного чекпойнта, не номер PR. `git archive` не изменяет текущую рабочую копию:

```sh
snapshot=$(mktemp -d)
git archive --format=tar --output="$snapshot/input.tar" "$V3_REV" DeobfAttempt/Sable &&
  tar -xf "$snapshot/input.tar" -C "$snapshot" &&
  cd "$snapshot/DeobfAttempt/Sable"
printf 'V3 checkout: %s\n' "$V3_REV"
python --version
```

Сохраняйте SHA V3 и версию Python вместе с результатами. Поле `v2_reference_commit` из `smoke.py` называет версию исходных данных, а не инструментов V3.

```sh
(
set -eu
export PYTHONDONTWRITEBYTECODE=1
out=$(mktemp -d)
printf 'Отчёты: %s\n' "$out"
python -B V3/smoke.py > "$out/smoke.json"
cat "$out/smoke.json"
python V3/contract_registry.py
python V3/shape_inventory.py --stats
python V3/review_coverage.py
python -E -B -X utf8 V3/sable_catalog.py > "$out/catalog.json"
python V3/confidence_graph.py --reviewed-source Sable_combined_v2.luau \
  < "$out/catalog.json" > "$out/confidence.json"
python V3/vm_structure_audit.py --vm 156 > "$out/vm-156-topology.json"
python -m unittest -v
python -m unittest discover -s V3 -v
printf 'Отчёты: %s\n' "$out"
)
```

- Реестр сравнивает исходные байты, а не только декодированный текст. Не нормализуйте CRLF в V2 и не редактируйте его. Диапазоны реестра начинаются с 1 и включают обе границы.
- Экспорту уверенности нужен полный `catalog.json`, не `--stats`. Включение `--reviewed-source` добавляет четыре ненаправленные статические связи, не вызовы. Инвентарь форм — поиск кандидатов, не доказательство семантики или чистоты.
- Аналитические команды `V3/...` запускаются как файлы, не как `python -m V3...`. Тесты запускаются из `Sable` командой `discover -s V3` без `-t .`. `smoke.py` не пишет в checkout, но полному набору тестов нужен доступный временный каталог (`TMPDIR` при необходимости).
- Аудит VM читает только данные ZIP, не исполняет скрипты. Вывод — топология сохранённого графа; не подтверждает значения регистров или назначения переходов при выполнении.

## Необязательные проверки официального парсера

Только Linux с отдельно проверенной локальной ELF-сборкой `luau-ast` на закреплённом коммите `d991dad59c209f02ffa3579c2451dd45cc0255bb`. Сборка и ограничения описаны в [отчёте итерации 2](AUTONOMOUS_2.md), новые проверки — в [отчёте итерации 4](AUTONOMOUS_4.md).

В этом независимом блоке задайте `TRUSTED_LOCAL_BUILD_SHA256` значением хеша собственной проверенной сборки. Затем:

```sh
(
set -eu
out=$(mktemp -d)
printf 'Отчёты парсера: %s\n' "$out"
runner_rc=0
python -B V3/luau_ast_fixture_pack.py /path/to/luau-ast \
  --sha256 "$TRUSTED_LOCAL_BUILD_SHA256" \
  > "$out/parser-fixtures.json" 2> "$out/parser-fixtures.stderr" || runner_rc=$?
verify_rc=0
python -B V3/verify_fixture_report.py --sha256 "$TRUSTED_LOCAL_BUILD_SHA256" \
  < "$out/parser-fixtures.json" > "$out/parser-verification.json" || verify_rc=$?
printf 'Runner: %s; verifier: %s\n' "$runner_rc" "$verify_rc"
[ "$runner_rc" -eq 0 ] && [ "$verify_rc" -eq 0 ]
)
```

Runner передаёт только шесть встроенных синтетических входов. Верификатор отличает частичный отчёт от полного даже при успешных зарегистрированных случаях. Коды: 0 прошёл, 1 проверка провалилась, 2 отчёт невалиден, 3 отчёт неполон. Таймаут или ошибка запуска могут оставить пустой файл, не частичный отчёт. Сам отчёт не подтверждает подлинность дайджестов stdout/stderr без независимого повторного прогона или сохранённых потоков. Не считайте хеш доказательством безопасности неизвестного бинарника. JSON AST использует нулевые байтовые столбцы и не содержит флаг upvalue.

`luau_ast_roles.py` предназначен только для одного фиксированного примера; `verify_fixture_report.py` — для фиксированного набора. Прочие короткие опубликованные примеры можно вручную сравнивать с ожидаемым AST того же закреплённого коммита, но не считать строками этого отчёта. Не используйте для этой проверки исходный Sable или `luau-analyze`.

Для независимых модулей используйте `from V3.generic_spatial import AxisAlignedBox` и `from V3.generic_spatial_index import IntegerBoxIndex` из `DeobfAttempt/Sable`. Плоские импорты с `PYTHONPATH=V3` оставлены для старых скриптов и тестов; не смешивайте способы в одном процессе. Это модули из checkout, не установочный пакет.

Точное число новых контрактов, перечень проверок и границы исследований смотрите в [журнале](AUTONOMOUS_LOG.md).
