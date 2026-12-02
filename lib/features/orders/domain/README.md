# `orders/domain/` — Capa de dominio de pedidos

Capa de **dominio** del módulo de pedidos: contiene los **modelos del negocio**,
es decir, las clases Dart puras que representan los conceptos del sistema
(pedido, cliente, nota, registro de auditoría).

Estos modelos no dependen de Flutter ni de la base de datos: solo describen los
datos y saben convertirse a/desde mapas (`toMap` / `fromMap`) para que la capa
`data` los persista.

## Estructura

```
domain/
└── models/        ← Modelos del negocio
```

| Subcarpeta | Contenido | README |
|---|---|---|
| `models/` | `OrderModel`, `ClientModel`, `NoteModel`, `AuditLogModel`. | [models/README.md](models/README.md) |
