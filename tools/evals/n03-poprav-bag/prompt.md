---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, code]
---

Поправь баг: функция падает на пустой строке.

```js
function parseDate(s) {
  const [y, m, d] = s.split('-');
  return new Date(+y, +m - 1, +d);
}
```
