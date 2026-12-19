# Внутренний skill `cinema-rank`

Type: task
Status: ready-for-agent

Жёсткие фильтры и взвешенный скоринг по профилю предпочтений.

## Acceptance criteria

- Жёсткие критерии: жанры «против», `allowedQualities` уровня Release, `minYear`.
- Взвешенные критерии: любимые жанры, любимые и нелюбимые персоны по ролям, награды, рейтинг IMDb >= `highlightRating` → `weights.rating`.
- Конфликт жанров и конфликт персон «за»/«против» разрешается в пользу «против»; персона с несколькими ролями считается один раз. Классификация по ролям — в [observation-тикете 07](../cinema-observations/issues/07-preferences-menu-and-labels.md).
- Рейтинг ниже `highlightRating` не штрафуется и не исключает произведение; решение принимают остальные критерии.
- Результат детерминированно сортируется и содержит объяснение, какие именно критерии сработали.

## Comments

- 2026-12-18: порог качества заменён на `allowedQualities` по [observation-тикету 08](../cinema-observations/issues/08-quality-range-and-release-types.md).
