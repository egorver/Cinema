# Убрать поле interesting из разделов источника

Type: task
Status: done

Сейчас описание источника хранит у каждого раздела поле `interesting`, но по факту в структуру сайта попадают только интересующие нас разделы. Поле дублирует этот факт. Предложение: удалить `interesting` и считать, что все разделы, внесённые в структуру источника, мы и наблюдаем.

## Acceptance criteria

- Поле `interesting` убрано из `config/sources.example.yaml` и из `config/sources.yaml`, если он существует.
- `cinema-manage` больше не предлагает, не запрашивает и не записывает `interesting` при добавлении и изменении разделов.
- `cinema-crawl` обходит все разделы, перечисленные в структуре источника, без проверки флага.
- Упоминания `interesting` убраны из `scripts/check-skills.ps1`, `adapters/example.md` и spec фичи `cinema-skills`; в основных тикетах при необходимости добавлена только ссылка на этот observation-тикет.

## Comments

- Поле удалено из шаблона и из локального `config/sources.yaml`. Skills `cinema-manage` и `cinema-crawl` больше не используют флаг: все разделы, внесённые в структуру источника, считаются наблюдаемыми. В `scripts/check-skills.ps1` добавлены проверки на отсутствие поля в шаблоне и в skills; `scripts/check-skills.ps1` проходит (`pwsh`).
