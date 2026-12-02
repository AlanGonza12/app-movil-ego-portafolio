# `features/logistics/` — Logística y despachos

Gestiona la etapa de **despacho** de los pedidos: asignar el courier, registrar
el número de seguimiento (tracking), confirmar el envío e imprimir la etiqueta.

Solo tiene capa de **presentación**: opera sobre los pedidos a través del
`OrderRepository` de [`orders`](../orders/README.md).

## Estructura

```
logistics/
└── presentation/
    └── pages/        ← Pantalla de logística y despachos
```

| Subcarpeta | README |
|---|---|
| `presentation/` | [presentation/README.md](presentation/README.md) |
| `presentation/pages/` | [presentation/pages/README.md](presentation/pages/README.md) |

## Qué resuelve

- Lista los pedidos en estado **"Listo para entrega"** o **"Enviado"**.
- **Asigna el courier** según la dirección (Región Metropolitana / Santiago →
  Starken; resto → Chilexpress).
- Permite **ingresar el tracking ID** y confirmar el despacho, lo que cambia el
  estado a "Enviado" y dispara el **correo de seguimiento** al cliente.
- Genera e **imprime una etiqueta de envío** (PDF en formato rollo 80 mm).

Es el panel principal del rol **Trabajador** dentro de `MainShell`.
