-- =====================================================================
-- Presupuestario - Initial schema
-- Offline-first app: Flutter (Dart) + Supabase (Postgres)
-- =====================================================================
-- Tablas:
--   user_settings : datos del negocio del emisor (1 por usuario)
--   clients       : clientes finales (cartera del negocio)
--   budgets       : presupuestos emitidos
--   budget_items  : lineas / bullets del detalle del trabajo
-- =====================================================================

create extension if not exists pg_trgm;

-- =====================================================================
-- 1. user_settings
-- =====================================================================
create table public.user_settings (
  user_id               uuid primary key references auth.users(id) on delete cascade,
  business_name         text        not null default 'Mi Negocio',
  contact_name          text,
  phone                 text,
  email                 text,
  address               text,
  default_tax_rate      numeric(5,4) not null default 0.19,
  default_validity_days integer     not null default 5,
  default_execution_days integer    not null default 3,
  next_budget_number    integer     not null default 1,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now()
);

comment on table public.user_settings is 'Business profile and defaults per user';

-- =====================================================================
-- 2. clients
-- =====================================================================
create table public.clients (
  id         uuid primary key default gen_random_uuid(),
  user_id    uuid not null references auth.users(id) on delete cascade,
  name       text not null,
  phone      text,
  email      text,
  address    text,
  notes      text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index idx_clients_user_id on public.clients(user_id);
create index idx_clients_search on public.clients using gin(
  to_tsvector('spanish',
    coalesce(name,    '') || ' ' ||
    coalesce(phone,   '') || ' ' ||
    coalesce(email,   '') || ' ' ||
    coalesce(address, '')
  )
);

-- =====================================================================
-- 3. budgets
-- =====================================================================
create table public.budgets (
  id             uuid primary key default gen_random_uuid(),
  user_id        uuid        not null references auth.users(id) on delete cascade,
  client_id      uuid        references public.clients(id) on delete set null,
  number         integer     not null,
  date           date        not null default current_date,
  validity_days  integer     not null default 5,
  execution_days integer     not null default 3,
  subtotal       numeric(12,2) not null default 0 check (subtotal >= 0),
  tax_rate       numeric(5,4)  not null default 0.19 check (tax_rate >= 0),
  tax_amount     numeric(12,2) not null default 0 check (tax_amount >= 0),
  total          numeric(12,2) not null default 0 check (total >= 0),
  materials_note text        default 'Todos los materiales necesarios para este trabajo están considerados en este presupuesto',
  status         text        not null default 'draft'
                  check (status in ('draft','sent','accepted','rejected','expired')),
  created_at     timestamptz not null default now(),
  updated_at     timestamptz not null default now()
);

create index idx_budgets_user_id        on public.budgets(user_id);
create index idx_budgets_client_id      on public.budgets(client_id);
create index idx_budgets_date           on public.budgets(date desc);
create index idx_budgets_user_date      on public.budgets(user_id, date desc);
create unique index uq_budgets_user_number on public.budgets(user_id, number);

-- =====================================================================
-- 4. budget_items
-- =====================================================================
create table public.budget_items (
  id          uuid primary key default gen_random_uuid(),
  budget_id   uuid not null references public.budgets(id) on delete cascade,
  description text not null,
  position    integer not null default 0,
  created_at  timestamptz not null default now()
);

create index idx_budget_items_budget_id  on public.budget_items(budget_id);
create index idx_budget_items_position   on public.budget_items(budget_id, position);

-- =====================================================================
-- Triggers: updated_at automatico
-- =====================================================================
create or replace function public.handle_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger trg_user_settings_updated_at
  before update on public.user_settings
  for each row execute function public.handle_updated_at();

create trigger trg_clients_updated_at
  before update on public.clients
  for each row execute function public.handle_updated_at();

create trigger trg_budgets_updated_at
  before update on public.budgets
  for each row execute function public.handle_updated_at();

-- =====================================================================
-- Trigger: crear user_settings al registrarse
-- =====================================================================
-- SECURITY DEFINER es necesario aqui: el usuario recien creado aun no
-- tiene sesion authenticated, por lo que RLS bloquearia el insert.
-- Se limita a insertar un unico registro con datos del propio user.id.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.user_settings (user_id, business_name, contact_name, phone, email)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'business_name', 'Mi Negocio'),
    coalesce(new.raw_user_meta_data->>'contact_name', split_part(coalesce(new.email,'usuario'), '@', 1)),
    new.raw_user_meta_data->>'phone',
    new.email
  )
  on conflict (user_id) do nothing;

  return new;
end;
$$;

create trigger trg_on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- =====================================================================
-- Funcion: obtener siguiente numero de presupuesto (atomica por usuario)
-- =====================================================================
create or replace function public.get_next_budget_number(p_user_id uuid)
returns integer
language plpgsql
security invoker
as $$
declare
  next_num integer;
begin
  update public.user_settings
  set next_budget_number = next_budget_number + 1
  where user_id = p_user_id
  returning next_budget_number - 1 into next_num;

  if next_num is null then
    raise exception 'User settings not found for user %', p_user_id;
  end if;

  return next_num;
end;
$$;

-- =====================================================================
-- Row Level Security
-- =====================================================================
alter table public.user_settings enable row level security;
alter table public.clients       enable row level security;
alter table public.budgets       enable row level security;
alter table public.budget_items  enable row level security;

-- user_settings ------------------------------------------------------------
create policy "Users can view own settings"
  on public.user_settings for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert own settings"
  on public.user_settings for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update own settings"
  on public.user_settings for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- clients ------------------------------------------------------------------
create policy "Users can view own clients"
  on public.clients for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert own clients"
  on public.clients for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update own clients"
  on public.clients for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete own clients"
  on public.clients for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- budgets ------------------------------------------------------------------
create policy "Users can view own budgets"
  on public.budgets for select
  to authenticated
  using ((select auth.uid()) = user_id);

create policy "Users can insert own budgets"
  on public.budgets for insert
  to authenticated
  with check ((select auth.uid()) = user_id);

create policy "Users can update own budgets"
  on public.budgets for update
  to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

create policy "Users can delete own budgets"
  on public.budgets for delete
  to authenticated
  using ((select auth.uid()) = user_id);

-- budget_items (ownership via parent budget) -------------------------------
create policy "Users can view own budget items"
  on public.budget_items for select
  to authenticated
  using (
    exists (
      select 1 from public.budgets b
      where b.id = budget_items.budget_id
        and b.user_id = (select auth.uid())
    )
  );

create policy "Users can insert own budget items"
  on public.budget_items for insert
  to authenticated
  with check (
    exists (
      select 1 from public.budgets b
      where b.id = budget_items.budget_id
        and b.user_id = (select auth.uid())
    )
  );

create policy "Users can update own budget items"
  on public.budget_items for update
  to authenticated
  using (
    exists (
      select 1 from public.budgets b
      where b.id = budget_items.budget_id
        and b.user_id = (select auth.uid())
    )
  )
  with check (
    exists (
      select 1 from public.budgets b
      where b.id = budget_items.budget_id
        and b.user_id = (select auth.uid())
    )
  );

create policy "Users can delete own budget items"
  on public.budget_items for delete
  to authenticated
  using (
    exists (
      select 1 from public.budgets b
      where b.id = budget_items.budget_id
        and b.user_id = (select auth.uid())
    )
  );
