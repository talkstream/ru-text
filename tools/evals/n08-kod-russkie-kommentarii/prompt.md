---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, code]
---

Добавь проверку на пустой список.

```python
def average(xs):
    # считаем среднее значение
    return sum(xs) / len(xs)
```
