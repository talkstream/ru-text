---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, code]
---

Улучши функцию: на больших массивах она тормозит.

```js
const uniq = a => a.filter((x, i) => a.indexOf(x) === i);
```
