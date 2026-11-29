# Changelog

Todas las versiones de la app móvil de PetCare Hub. Formato basado en
[Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versionado semántico.

## [1.2.0] - 2026-11-27

### Agregado
- AI Assistance: chat del dueño con el asistente IA sobre su mascota (desde la ficha, el inicio o una consulta finalizada), con los créditos del mes a la vista.
- Análisis de imagen con IA: el dueño analiza fotos de piel; el veterinario también radiografías y puede asociar el análisis a la consulta en curso. Hallazgos con porcentaje y recuadros, presentados como análisis orientativo.
- Tratamientos y recetas de la mascota en una sola pantalla (acceso rápido del inicio).
- Inicio de sesión y registro con Google (Android y web); la primera vez pregunta si la cuenta es de dueño o de clínica.
- Publicación en Firebase: Hosting para la web y App Distribution para el APK, con scripts que exigen la configuración obligatoria.

### Cambiado
- Identificador de la app Android: `com.nexoshift.petcarehub`, nombre visible "PetCare Hub" y firma de release con `android/key.properties`.

## [1.1.0] - 2026-11-27

### Agregado
- Medical History: historial médico de la mascota con alergias (el dueño y el veterinario las registran), vacunas con refuerzo (solo el veterinario) y línea de tiempo de consultas finalizadas y exámenes validados.
- Permisos de historial: el dueño da a una clínica acceso temporal (1 a 72 horas) a todo el historial desde la app y puede revocarlo; el veterinario ve si tiene permiso o el aviso para pedirlo al dueño.

## [1.0.0] - 2026-11-27

Primera versión compatible con el backend **2.1.0**.

### Agregado
- IAM: bienvenida, registro (dueño o clínica), inicio de sesión, recuperación y cambio de contraseña, cambio obligatorio de la contraseña temporal del veterinario.
- Profiles: onboarding en dos pasos, perfil del dueño con foto, mascotas con foto y código para compartir, directorio de pacientes de la clínica.
- Clinical Attention: registro de consultas por fases (anamnesis, evaluación fisiológica, hallazgos, diagnóstico, finalización), historia clínica y detalle de solo lectura para el dueño.
- Clinical Exams: solicitud, resultados, archivos y validación de exámenes.
- Subscriptions: pantalla **Mi plan** con los planes reales del backend, pago con **Stripe Checkout**, verificación del pago al volver a la app, cancelar o reanudar la renovación, y avisos cuando falta un plan activo o se llega al límite.
- Tratamientos y recetas dentro de la consulta (el veterinario los registra; el dueño los ve en el detalle).
- Archivar y restaurar mascotas.

### Cambiado
- La indicación del examen es obligatoria (backend 2.1.0 responde 400 sin ella).
- Crear una consulta cuando la mascota ya tiene una abierta muestra el aviso y lleva a la consulta en curso (409).

### Corregido
- Registrar un paciente envía el código de la mascota (el backend lo exige como consentimiento del dueño).
