# EGO — Sistema de Gestión de Pedidos

Aplicación móvil (Flutter) para la gestión de pedidos de postventa de la PyME **EGO**.
Permite registrar pedidos, hacer seguimiento de su estado, gestionar la
logística de despacho, generar comprobantes en PDF, administrar usuarios y
revisar métricas de negocio. Funciona **offline** (base de datos local SQLite)
y se **sincroniza con la nube** (Firebase) cuando hay conexión.

> **Contexto académico y equipo colaborador**
> - **Institución:** Universidad Autónoma de Chile — Asignatura *Desarrollo de Aplicaciones Móviles*
> - **Modalidad:** Trabajo grupal colaborativo desarrollado por un **equipo de 5 integrantes** (publicado en este portafolio como uno de los miembros del equipo colaborador, junto a 4 compañeros de grupo).
> - **Nota sobre este repositorio:** Esta es una versión pública de portafolio con la configuración de Firebase reemplazada por valores de ejemplo (`placeholders`) para proteger y no interferir con la instancia original del proyecto. Se publica únicamente con fines de exhibición de portafolio (sin licencia de código abierto).

---

## Índice

1. [Características principales](#1-características-principales)
2. [Roles de usuario](#2-roles-de-usuario)
3. [Arquitectura del proyecto](#3-arquitectura-del-proyecto)
4. [Estructura de carpetas](#4-estructura-de-carpetas)
5. [Almacenamiento de datos](#5-almacenamiento-de-datos)
6. [Tecnologías y dependencias](#6-tecnologías-y-dependencias)
7. [Configuración de Firebase (nuevo proyecto)](#7-configuración-de-firebase-nuevo-proyecto)
8. [Cómo ejecutar el proyecto](#8-cómo-ejecutar-el-proyecto)
9. [Configuración de correo (SMTP)](#9-configuración-de-correo-smtp)
10. [Pruebas automatizadas](#10-pruebas-automatizadas)
11. [Mapa de READMEs por carpeta](#11-mapa-de-readmes-por-carpeta)

---

## 1. Características principales

| Módulo | Qué hace |
|---|---|
| **Autenticación** | Inicio de sesión, registro de personal pre-autorizado, recuperación de contraseña y **sesión única** por usuario (cierra la sesión si se entra en otro dispositivo). |
| **Pedidos** | Crear, editar, buscar (con filtros y paginación), cambiar de estado, cancelar con motivo, agregar notas internas e historial de cambios (auditoría). |
| **Logística** | Asignación de courier según la dirección, ingreso del número de seguimiento (tracking), confirmación de despacho e impresión de etiquetas. |
| **Comprobantes PDF** | Generación de comprobantes de pedido con marca de agua de "copia/reimpresión", vista previa y descarga. |
| **Dashboard** | Panel del administrador con ingresos, rankings de productos y zonas, exportación a CSV; panel del trabajador con conteo de pedidos por estado. |
| **Usuarios** | Alta, edición y activación/desactivación de trabajadores y administradores (gestión de roles). |
| **Respaldos** | Respaldo automático diario de la base de datos local (se conservan 30 días). |
| **Registro de errores** | Captura global de excepciones y panel técnico para que el administrador las revise. |

---

## 2. Roles de usuario

La app define dos roles, almacenados en Firestore y replicados en las
preferencias locales:

- **Administrador (`Admin`)**: acceso total. Ve el Panel de Control con métricas,
  gestiona usuarios, exporta reportes, revisa logs de errores, edita pedidos y
  el historial de notas.
- **Trabajador (`Trabajador`)**: rol operativo. Ve el panel de seguimiento, crea
  pedidos y gestiona la logística de despacho.

La interfaz de navegación (barra inferior) cambia automáticamente según el rol.

---

## 3. Arquitectura del proyecto

El código sigue una organización **por funcionalidades (feature-first)** con una
capa **`core`** transversal. Cada funcionalidad se divide internamente en capas:

```
feature/
├── data/          ← Acceso a datos: repositorios y servicios (SQLite, Firebase, SMTP, API)
├── domain/        ← Reglas y modelos del negocio (clases puras, sin Flutter)
│   └── models/
└── presentation/  ← Interfaz de usuario
    ├── pages/     ← Pantallas (widgets)
    └── providers/ ← Estado (Riverpod)
```

Flujo general de datos:

```
Pantalla (presentation)
   │  llama
   ▼
Repositorio / Servicio (data)
   │  usa modelos de
   ▼
Modelos (domain/models)
   │  persiste en
   ▼
SQLite local  ──sincroniza──►  Firebase (Firestore / Auth)
```

El estado de la integración de transporte (HU10) se gestiona con **Riverpod**.
El resto de las pantallas usa `setState` y `FutureBuilder`/`StreamBuilder`, más
un `ValueNotifier` global (`OrderRepository.onOrdersChanged`) que avisa a todas
las vistas cuando cambian los pedidos.

---

## 4. Estructura de carpetas

```
lib/
├── main.dart                 ← Punto de entrada: inicializa Firebase, respaldos y captura de errores
├── firebase_options.dart     ← Configuración autogenerada de Firebase por plataforma
│
├── core/                     ← Código compartido por todas las funcionalidades
│   ├── error/                ← Registro de errores del sistema (modelo + servicio)
│   ├── network/              ← Base de datos SQLite y respaldos
│   ├── theme/                ← Tema visual de la app (colores, tipografía)
│   └── widgets/              ← Widgets y formateadores reutilizables (RUT, moneda, filtros)
│
└── features/                 ← Funcionalidades del negocio
    ├── auth/                 ← Login, registro y recuperación de contraseña
    ├── dashboard/            ← Paneles de inicio (admin y trabajador) + logs de errores
    ├── logistics/            ← Despachos, couriers y etiquetas
    ├── orders/               ← Pedidos: datos, modelos, pantallas y estado de transporte
    └── users/               ← Perfil, preferencias y gestión de usuarios
```

Cada carpeta de `lib/` contiene su propio `README.md` que explica en detalle
qué hace cada archivo (ver el [mapa de READMEs](#11-mapa-de-readmes-por-carpeta)).

---

## 5. Almacenamiento de datos

La app combina cuatro mecanismos de persistencia:

| Mecanismo | Dónde | Para qué |
|---|---|---|
| **SQLite** (`ego_database.db`) | Local (dispositivo) | Pedidos, detalle de productos, auditoría y logs de errores. Es la fuente principal offline. |
| **Cloud Firestore** | Nube (Firebase) | Espejo de pedidos y auditoría + colección `usuarios` (roles, sesión). Permite trabajo multi-dispositivo. |
| **Firebase Auth** | Nube (Firebase) | Credenciales, recuperación de contraseña y control de sesión. |
| **SharedPreferences** | Local (dispositivo) | Sesión activa (rol, correo, `session_id`) y preferencias del perfil. |

La base SQLite se versiona y migra automáticamente (ver
[`core/network`](lib/core/network/README.md)). Toda la operación vive en un
único archivo `.db`, por lo que respaldarlo equivale a respaldar todo el negocio.

---

## 6. Tecnologías y dependencias

- **Flutter / Dart** (SDK Dart `^3.11.4`)
- **firebase_core, firebase_auth, cloud_firestore** — backend en la nube
- **flutter_riverpod** — gestión de estado (transporte)
- **sqflite** + **path** — base de datos local
- **shared_preferences** — preferencias y sesión local
- **pdf, printing, syncfusion_flutter_pdfviewer** — generación, impresión y vista de PDF
- **file_picker** — guardar archivos (PDF, CSV) elegidos por el usuario
- **google_fonts** — tipografía (Poppins)
- **intl** — formato de fechas y montos (es_CL)
- **uuid** — identificadores de sesión únicos

El listado completo y sus versiones están en [`pubspec.yaml`](pubspec.yaml).

---

## 7. Configuración de Firebase (nuevo proyecto)

Por seguridad, `firebase.json`, `lib/firebase_options.dart` y `android/app/google-services.json` contienen **valores de ejemplo** en este repositorio. Para ejecutar la aplicación conectada a tu propio entorno de Firebase:

1. Crea un proyecto nuevo en [Firebase Console](https://console.firebase.google.com/).
2. Activa los servicios que utiliza la app:
   - **Authentication** → habilita el proveedor **Correo electrónico / Contraseña**.
   - **Cloud Firestore** → crea la base de datos (colecciones principales: `usuarios`, `pedidos` y auditoría).
3. Instala e inicia sesión en las herramientas CLI de Firebase y FlutterFire:

```bash
npm install -g firebase-tools
firebase login
dart pub global activate flutterfire_cli
```

4. Desde la raíz del proyecto, regenera la configuración para tu cuenta y plataformas:

```bash
flutterfire configure
```

Este comando actualizará automáticamente `lib/firebase_options.dart`, `firebase.json` y `android/app/google-services.json` con las credenciales de tu propio proyecto.

---

## 8. Cómo ejecutar el proyecto

```bash
# 1. Instalar dependencias
flutter pub get

# 2. (Si aún no lo hiciste) Conectar tu proyecto Firebase
flutterfire configure

# 3. Ejecutar en un dispositivo o emulador conectado
flutter run
```

El proyecto está configurado para **Android, iOS, Web, Windows, Linux y macOS**.
> Nota: el envío de correos SMTP directo no funciona en **Web** (ver la sección
> siguiente); el resto de funcionalidades sí.

---

## 9. Configuración de correo (SMTP)

El envío de notificaciones de despacho usa configuración SMTP por
`--dart-define`, sin guardar credenciales en el código fuente:

```bash
flutter run \
  --dart-define=SMTP_HOST=smtp.example.com \
  --dart-define=SMTP_PORT=587 \
  --dart-define=SMTP_USERNAME=usuario@example.com \
  --dart-define=SMTP_PASSWORD=clave_segura \
  --dart-define=SMTP_FROM_EMAIL=postventa@example.com \
  --dart-define=SMTP_FROM_NAME="EGO Postventa" \
  --dart-define=SMTP_USE_STARTTLS=true
```

Para SMTP SSL directo usa `SMTP_USE_SSL=true` y normalmente `SMTP_PORT=465`.
Cuando un pedido pasa a despacho y se guarda su `tracking_id`, la app renderiza
una plantilla HTML responsiva y envía la notificación al correo del cliente. Si
SMTP no está configurado, el pedido se actualiza igual y el envío se omite
(registrándose en la auditoría). Detalle en
[`orders/data`](lib/features/orders/data/README.md).

---

## 10. Pruebas automatizadas

Las pruebas viven en la carpeta `test/`:

| Archivo | Qué verifica |
|---|---|
| `email_template_service_test.dart` | Renderizado de la plantilla de correo y escape de HTML. |
| `transport_api_service_test.dart` | Cliente de la API de transporte (validaciones, timeouts, fallos de red). |
| `transport_provider_test.dart` | Estado global de transporte con Riverpod (loading/success/error y caché). |
| `widget_test.dart` | Prueba de interfaz básica de la app. |

Ejecutar con:

```bash
flutter test
```

---

## 11. Mapa de READMEs por carpeta

Cada directorio dentro de `lib/` tiene un README propio. Resumen:

- [`lib/`](lib/README.md) — visión general de `main.dart` y la organización del código.
- [`lib/core/`](lib/core/README.md) — código transversal.
  - [`core/error/`](lib/core/error/README.md) — registro de errores.
  - [`core/network/`](lib/core/network/README.md) — SQLite y respaldos.
  - [`core/theme/`](lib/core/theme/README.md) — tema visual.
  - [`core/widgets/`](lib/core/widgets/README.md) — widgets y formateadores reutilizables.
- [`lib/features/`](lib/features/README.md) — funcionalidades del negocio.
  - [`features/auth/`](lib/features/auth/README.md) — autenticación.
  - [`features/dashboard/`](lib/features/dashboard/README.md) — paneles e inicio.
  - [`features/logistics/`](lib/features/logistics/README.md) — despachos.
  - [`features/orders/`](lib/features/orders/README.md) — pedidos (el módulo más grande).
  - [`features/users/`](lib/features/users/README.md) — usuarios y preferencias.
