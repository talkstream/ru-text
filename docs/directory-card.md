# Карточка каталога Claude: три примера запросов

Для вставки в портал. Те же три запроса стоят в README.md, README.en.md и в `defaultPrompt` файла
`.codex-plugin/plugin.json`; менять их нужно во всех четырёх местах сразу. Запросы подобраны так, чтобы
каждый вёл к своему навыку по описаниям версии 3.0 (`docs/invocation-3.0.md`).

## По-русски

1. «Вычитай этот текст» — навык `ru-text`: исправленный текст и список правок.
2. «Прогони ru-text по этому письму» — навык `ru-check`: разбор по всему корпусу, файл не правится.
3. «Оцени текст от 0 до 10» — навык `ru-score`: балл по пяти шкалам.

## In English

1. "Вычитай этот текст" ("proofread this text") — the `ru-text` skill: the corrected text and a list of edits.
2. "Прогони ru-text по этому письму" ("run ru-text on this email") — the `ru-check` skill: a check against the whole corpus, no file edited.
3. "Оцени текст от 0 до 10" ("score this text from 0 to 10") — the `ru-score` skill: a score across five dimensions.
