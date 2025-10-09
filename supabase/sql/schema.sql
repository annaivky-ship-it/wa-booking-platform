-- Enable UUID generator extension
create extension if not exists "uuid-ossp";

-- Admin users table: list of user IDs with admin privileges
create table if not exists public.admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

create table if not exists public.performers (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  stage_name text not null,
  bio text,
  rate_base_cents integer,
  categories text[],
  whatsapp_number text,
  is_available boolean not null default false,
  media_urls text[],
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index if not exists performers_user_id_idx on public.performers(user_id);

-- Clients
create table if not exists public.clients (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null references auth.users(id) on delete cascade,
  full_name text not null,
  email text,
  phone text,
  whatsapp_number text,
  created_at timestamptz not null default now()
);
create index if not exists clients_user_id_idx on public.clients(user_id);

-- Services
create table if not exists public.services (
  id uuid primary key default uuid_generate_v4(),
  name text not null,
  category text,
  description text,
  unit text,
  min_duration_min integer,
  base_price integer,
  active boolean not null default true
  , constraint services_min_duration_chk check (min_duration_min is null or min_duration_min > 0)
  , constraint services_base_price_chk check (base_price is null or base_price >= 0)
);
create index if not exists services_name_idx on public.services(name);

-- Performer services (many‑to‑many)
create table if not exists public.performer_services (
  id uuid primary key default uuid_generate_v4(),
  performer_id uuid not null references public.performers(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete cascade,
  custom_price integer
);
create unique index if not exists performer_services_unique on public.performer_services(performer_id, service_id);

-- Availability slots
create table if not exists public.availability (
  id uuid primary key default uuid_generate_v4(),
  performer_id uuid not null references public.performers(id) on delete cascade,
  start_ts timestamptz not null,
  end_ts timestamptz not null,
  is_recurring boolean not null default false,
  rrule text
);
create index if not exists availability_performer_idx on public.availability(performer_id);

-- Bookings
create table if not exists public.bookings (
  id uuid primary key default uuid_generate_v4(),
  client_id uuid not null references public.clients(id) on delete cascade,
  performer_id uuid not null references public.performers(id) on delete cascade,
  service_id uuid not null references public.services(id) on delete cascade,
  start_ts timestamptz not null,
  end_ts timestamptz not null,
  location text,
  notes text,
  -- booking status values: pending → awaiting_payment → awaiting_admin → confirmed → cancelled/completed
  status text not null default 'pending' check (status in ('pending','awaiting_payment','awaiting_admin','confirmed','cancelled','completed')),
  total_amount_cents integer,
  deposit_cents integer,
  referral_cents integer,
  admin_notes text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
  , constraint bookings_time_chk check (start_ts < end_ts)
);
create index if not exists bookings_performer_idx on public.bookings(performer_id);
create index if not exists bookings_client_idx on public.bookings(client_id);

-- Payments
create table if not exists public.payments (
  id uuid primary key default uuid_generate_v4(),
  booking_id uuid not null references public.bookings(id) on delete cascade,
  method text,
  amount_cents integer,
  -- payment status: submitted when receipt uploaded, verified when admin approves
  status text not null default 'submitted' check (status in ('submitted','verified')),
  receipt_file_id text,
  verified_by uuid references auth.users(id),
  verified_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists payments_booking_idx on public.payments(booking_id);

-- Vetting applications
create table if not exists public.vetting_applications (
  id uuid primary key default uuid_generate_v4(),
  client_id uuid not null references public.clients(id) on delete cascade,
  event_date date not null,
  event_address text not null,
  -- vetting status: pending until admin reviews, then approved or rejected
  status text not null default 'pending' check (status in ('pending','approved','rejected')),
  reason text,
  id_file_id text not null,
  ip_address inet,
  submission_ts timestamptz not null default now(),
  decision_ts timestamptz,
  decision_by uuid references auth.users(id)
);
create index if not exists vetting_client_idx on public.vetting_applications(client_id);

-- Blacklist
create table if not exists public.blacklist (
  id uuid primary key default uuid_generate_v4(),
  full_name text,
  email text,
  phone text,
  reason text,
  -- blacklist status: active means banned, inactive means lifted
  status text not null default 'active' check (status in ('active','inactive')),
  created_at timestamptz not null default now(),
  added_by uuid references auth.users(id)
);

-- Audit log
create table if not exists public.audit_log (
  id uuid primary key default uuid_generate_v4(),
  actor_user_id uuid references auth.users(id),
  actor_role text,
  action text not null,
  details jsonb,
  ip_address inet,
  ts timestamptz not null default now()
);
create index if not exists audit_log_ts_idx on public.audit_log(ts);

-- Automatically update the updated_at timestamp when rows are modified
create or replace function public.set_updated_at() returns trigger as $$
begin
  new.updated_at = now();
  return new;
end;
$$ language plpgsql;

-- Trigger for performers
create trigger performers_set_updated_at
before update on public.performers
for each row execute procedure public.set_updated_at();

-- Trigger for bookings
create trigger bookings_set_updated_at
before update on public.bookings
for each row execute procedure public.set_updated_at();