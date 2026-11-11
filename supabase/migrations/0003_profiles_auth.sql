-- 0003_profiles_auth.sql
create table public.profiles (
  id                    uuid primary key references auth.users(id) on delete cascade,
  phone_e164            text unique,
  role                  public.user_role not null default 'patient',
  role_confirmed_at     timestamptz,
  pharmacy_id           text references public.pharmacies(id) on delete set null,
  pharmacy_verified     boolean not null default false,
  pharmacy_verified_at  timestamptz,
  pharmacy_verified_by  uuid references auth.users(id) on delete set null,
  display_name          text,
  created_at            timestamptz not null default now(),
  updated_at            timestamptz not null default now(),
  constraint verified_pharmacy_requires_binding
    check (not pharmacy_verified or pharmacy_id is not null),
  constraint patient_has_no_pharmacy
    check (role = 'pharmacist' or pharmacy_id is null)
);

create index profiles_pharmacy_idx
  on public.profiles (pharmacy_id)
  where pharmacy_id is not null;

-- Every auth user gets a profile. Role selection happens later via claim_role.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.profiles (id, phone_e164)
  values (new.id, new.phone)
  on conflict (id) do nothing;
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create or replace function public.claim_role(p_role public.user_role)
returns public.profiles
language plpgsql
security definer
set search_path = public
as $$
declare
  result public.profiles;
begin
  if auth.uid() is null then
    raise exception 'not authenticated' using errcode = '28000';
  end if;

  update public.profiles
     set role = p_role,
         role_confirmed_at = now(),
         updated_at = now()
   where id = auth.uid()
     and role_confirmed_at is null;

  if not found then
    raise exception 'role already confirmed' using errcode = 'P0001';
  end if;

  select * into result from public.profiles where id = auth.uid();
  return result;
end;
$$;
