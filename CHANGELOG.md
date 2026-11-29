# Changelog

Todas las versiones de la app móvil de PetCare Hub. Formato basado en
[Keep a Changelog](https://keepachangelog.com/es-ES/1.1.0/); versionado semántico.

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
