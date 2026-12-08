# TuningSpec & Build Hub – модель C4 (ЛР № 8)

Модель архітектури системи TuningSpec & Build Hub у Structurizr DSL.

- `workspace.dsl` – модель і подання (контекст, контейнери, компоненти TuningSpec API, динамічна UC-14, розгортання Production);
- `docs/adr/` – архітектурні рішення ADR-01…ADR-04;
- `diagrams/` – експортовані діаграми.

## Запуск

```
docker pull structurizr/structurizr
docker run -it --rm -p 8080:8080 -v ШЛЯХ_ДО_ЦІЄЇ_ПАПКИ:/usr/local/structurizr structurizr/structurizr local
```

Відкрити http://localhost:8080.

Перевірка синтаксису без браузера:

```
docker run -it --rm -v ШЛЯХ_ДО_ЦІЄЇ_ПАПКИ:/usr/local/structurizr structurizr/structurizr validate -workspace /usr/local/structurizr/workspace.dsl
```
