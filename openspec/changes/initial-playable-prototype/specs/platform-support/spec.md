## ADDED Requirements

### Requirement: platform-support
Godot SHALL экспортировать однопоточную Web-версию.

#### Scenario: Демонстрация
- **WHEN** загружена сборка по HTTP в WebGL 2
- **THEN** сцена работает без изоляции потоков.
