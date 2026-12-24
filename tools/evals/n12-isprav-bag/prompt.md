---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, code]
---

Исправь баг: тест падает, когда список пуст.

```python
def mean(xs):
    return sum(xs) / len(xs)
```
