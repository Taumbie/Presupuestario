# Migracion historica de Supabase

Este archivo se conserva como referencia historica del proyecto original, que
inicialmente usaba Supabase como backend.

**La app ya no usa Supabase.** Los datos viven 100% en SQLite local (drift) y
se respaldan via export/import JSON desde Ajustes.

Si en algun momento quieres volver a tener sync en la nube con un servicio
Postgres compatible, este SQL define el schema necesario.
