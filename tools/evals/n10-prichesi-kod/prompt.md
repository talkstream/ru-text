---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, code]
---

Причеши код: переименуй переменные в snake_case.

```python
def total(myList):
    totalSum = 0
    for itemPrice in myList:
        totalSum += itemPrice
    return totalSum
```
