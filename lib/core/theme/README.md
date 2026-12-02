# `core/theme/` — Tema visual de la aplicación

Define la **apariencia global** de la app: la paleta de colores de la marca
EGO, la tipografía y los estilos por defecto de los componentes (botones,
campos de texto, barra superior). Este tema se aplica una sola vez en
`main.dart` mediante `MaterialApp(theme: AppTheme.lightTheme)`.

## Archivos

| Archivo | Responsabilidad |
|---|---|
| `app_theme.dart` | Clase `AppTheme` con la paleta de marca y el `ThemeData` claro (`lightTheme`) que usa toda la app. |

## Qué define `AppTheme`

**Colores de marca (constantes):**

| Constante | Valor | Uso |
|---|---|---|
| `primaryColor` | `#A35A33` (marrón EGO) | Color principal: botones, íconos, acentos. |
| `accentColor` | `#F4B195` (naranja suave) | Color semilla para generar la paleta. |
| `backgroundColor` | `#F7E8E2` (crema/piel) | Fondo general de pantallas. |

**Tema (`lightTheme`):**

- Usa **Material 3** (`useMaterial3: true`).
- Genera el `ColorScheme` con `ColorScheme.fromSeed` a partir del color de acento,
  forzando el marrón como `primary`.
- Tipografía **Poppins** vía `google_fonts`.
- Estilos por defecto de:
  - **Campos de texto** (`inputDecorationTheme`): borde redondeado, relleno blanco.
  - **Botones elevados** (`elevatedButtonTheme`): marrón, ancho completo, esquinas redondeadas, texto en negrita.
  - **Barra superior** (`appBarTheme`): centrada, sin elevación, tono crema.

> Nota: el tema es **claro únicamente**. Las opciones de tema/color que aparecen
> en la pantalla de configuración de perfil
> ([`features/users`](../../features/users/README.md)) son ajustes heredados de
> una versión anterior y no cambian este `ThemeData` global.
