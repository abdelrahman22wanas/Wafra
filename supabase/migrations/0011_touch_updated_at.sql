-- 0011_touch_updated_at.sql
create or replace function public.touch_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_touch_updated_at
  before update on public.profiles
  for each row execute function public.touch_updated_at();

create trigger pharmacies_touch_updated_at
  before update on public.pharmacies
  for each row execute function public.touch_updated_at();

create trigger pharmacy_hours_touch_updated_at
  before update on public.pharmacy_hours
  for each row execute function public.touch_updated_at();

create trigger alert_subscriptions_touch_updated_at
  before update on public.alert_subscriptions
  for each row execute function public.touch_updated_at();

create trigger push_tokens_touch_updated_at
  before update on public.push_tokens
  for each row execute function public.touch_updated_at();
