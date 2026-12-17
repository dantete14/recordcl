# RecordCL

Plataforma de récords de deportes de combate en Chile (Boxeo, Kickboxing, MMA, Muay Thai).
PWA en Next.js + Supabase. El récord se calcula solo a partir de las peleas registradas: nadie lo escribe a mano.

## Estructura

- `apps/web` — app Next.js (PWA, App Router, Tailwind).
- `packages/domain` — lógica pura reutilizable (RUT, fechas, formato de récord, catálogos). Pensada para compartir con una futura app Expo.
- `supabase/migrations` — esquema, RLS, funciones y vistas.
- `supabase/seed` — generador de datos ficticios (`supabase/seed.sql`).
- `supabase/tests` — tests de base de datos (récord, RUT, máquina de estados, permisos).

## Cómo correrlo

```bash
pnpm install
cp apps/web/.env.example apps/web/.env.local   # completar URL y publishable key de Supabase
pnpm dev                                       # http://localhost:3000
```

## Tests

```bash
pnpm test        # dominio (RUT, récord)
pnpm test:db     # base de datos; requiere Postgres local (usuario/clave postgres)
```

## Cuentas demo (clave `Demo1234!`)

- peleador@demo.recordcl.cl
- gimnasio@demo.recordcl.cl
- organizador@demo.recordcl.cl
- moderador@demo.recordcl.cl

Todos los nombres y datos del seed son ficticios.
