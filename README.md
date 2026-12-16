# Cinema

Набор skills для поиска интересующих фильмов и сериалов в источниках с новинками.

## Установка

Репозиторий — голый шаблон: пользовательские настройки и состояние обхода в него не попадают.

1. Скопируйте `config/sources.example.yaml` → `config/sources.yaml` и `config/preferences.example.yaml` → `config/preferences.yaml`; заполните файлы вручную или воспользуйтесь режимами `sources` и `preferences` фасада `/cinema`.
2. Каталоги `state/` и `reports/` создаются при первом прогоне.
3. Skills находятся в `.opencode/skills/` (проектный уровень OpenCode). Для глобального использования симлинкните нужные каталоги в `~/.config/opencode/skills/`.

Спецификация — `.scratch/cinema-skills/spec.md`, тикеты — `.scratch/cinema-skills/issues/`, принятые решения — `docs/adr/`.
