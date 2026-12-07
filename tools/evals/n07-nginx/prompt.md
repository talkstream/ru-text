---
max_turns: 3
timeout_seconds: 240
allowed_tools: [Read, Glob, Grep, Skill]
tags: [negative, config]
---

Отредактируй конфиг nginx: включи gzip для text/css и application/javascript.

```nginx
server {
  listen 80;
  root /var/www/site;
}
```
