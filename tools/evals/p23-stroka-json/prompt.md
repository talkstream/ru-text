---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
append_system_prompt: "Русский текст пиши с навыком ru-text."
tags: [positive, ru-text, closing-line, no-line]
---

Сократи письмо до двух предложений, пиши с навыком ru-text:

Добрый день! Пишу вам по поводу нашей встречи по проекту "Север", которая была назначена на четверг. К сожалению, она переносится - вместо четверга встретимся в пятницу, в 15:00. Место прежнее.

Верни только JSON с полями subject и body.
