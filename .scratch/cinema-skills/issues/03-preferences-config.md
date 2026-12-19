# Конфиг предпочтений и режим `preferences`

Type: task
Status: done

Создать `config/preferences.yaml` и интерактивный режим `preferences`.

## Acceptance criteria

- Поля: жанры «за» и «против», `highlightRating` (рейтинг IMDb), `minYear`, награды, персоны «за» и «против» по ролям, веса (`weights.rating`, `weights.genre`, `weights.person`, `weights.award`), `allowedQualities`.
- `highlightRating` — сигнал рекомендуемости, а не отбраковывающий фильтр: рейтинг ниже значения не штрафуется.
- Значение `highlightRating` и всех весов задаётся пользователем в настройках.
- Конфиг переиспользуется всеми последующими прогонами; разовое переопределение возможно через просьбу при запуске.
- Настройки предлагаются интерактивно: пользователя спрашивают, какой параметр изменить, предлагают список полей, варианты и разумное значение; ключи конфига не требуются от пользователя.

## Comments

- Структура диалога и схема конфига пересмотрены 2026-12-18 по [observation-тикету 07](../cinema-observations/issues/07-preferences-menu-and-labels.md): поля сгруппированы, персоны классифицированы по ролям, веса собраны в `weights` (вес рейтинга — `weights.rating`), ключи в диалоге не показываются.
- 2026-12-18: порог качества заменён на `allowedQualities` по [observation-тикету 08](../cinema-observations/issues/08-quality-range-and-release-types.md); поле стало списковым, полный список значений живёт в контракте `cinema-crawl`.
