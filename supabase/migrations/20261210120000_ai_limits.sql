-- Everything the server remembers: how often the AI was used, never by whom.
-- Meals and photos are not here. They stay on the user's device.

create table public.app_settings (
  -- Only "true" is allowed, so the table can hold one row at most.
  id boolean primary key default true check (id),
  ai_enabled boolean not null default true
);
insert into public.app_settings default values;

create table public.quota_counters (
  day date not null,
  kind text not null check (kind in ('photo', 'chat')),
  scope text not null check (scope in ('device', 'ip', 'app')),
  -- A keyed hash that changes every day, or 'all' for the whole app.
  subject text not null,
  used int not null default 0 check (used >= 0),
  primary key (day, kind, scope, subject)
);

create table public.usage_daily (
  day date not null,
  kind text not null check (kind in ('photo', 'chat')),
  calls int not null default 0,
  errors int not null default 0,
  tokens_in bigint not null default 0,
  tokens_out bigint not null default 0,
  primary key (day, kind)
);

-- Row security with no policies: the public key can read and write nothing.
alter table public.app_settings enable row level security;
alter table public.quota_counters enable row level security;
alter table public.usage_daily enable row level security;

revoke all on public.app_settings, public.quota_counters, public.usage_daily
  from anon, authenticated;
grant select, insert, update, delete
  on public.app_settings, public.quota_counters, public.usage_daily
  to service_role;

create function public.utc_today() returns date
language sql stable set search_path = ''
as $$ select (now() at time zone 'utc')::date $$;

-- Takes one use, or says which limit is full. Nothing is counted on refusal.
create function public.consume_quota(
  p_kind text,
  p_device text,
  p_ip text,
  p_device_limit int,
  p_ip_limit int,
  p_app_limit int
) returns jsonb
language plpgsql set search_path = ''
as $$
declare
  today date := public.utc_today();
  device_used int;
  ip_used int;
  app_used int;
  refused text;
begin
  if not coalesce((select ai_enabled from public.app_settings), false) then
    return jsonb_build_object('outcome', 'ai_off');
  end if;

  -- One caller at a time. Without this, two requests could both see the last
  -- free use and both take it.
  perform pg_advisory_xact_lock(hashtext('consume_quota'));

  select
    coalesce(max(used) filter (where scope = 'device' and subject = p_device), 0),
    coalesce(max(used) filter (where scope = 'ip' and subject = p_ip), 0),
    coalesce(max(used) filter (where scope = 'app'), 0)
  into device_used, ip_used, app_used
  from public.quota_counters
  where day = today and kind = p_kind;

  refused := case
    when app_used >= p_app_limit then 'app'
    when ip_used >= p_ip_limit then 'ip'
    when device_used >= p_device_limit then 'device'
  end;
  if refused is not null then
    return jsonb_build_object('outcome', 'limit_reached', 'scope', refused);
  end if;

  insert into public.quota_counters as c (day, kind, scope, subject, used)
  values
    (today, p_kind, 'device', p_device, 1),
    (today, p_kind, 'ip', p_ip, 1),
    (today, p_kind, 'app', 'all', 1)
  on conflict (day, kind, scope, subject) do update set used = c.used + 1;

  delete from public.quota_counters where day < today - 7;

  return jsonb_build_object(
    'outcome', 'allowed',
    'left', least(
      p_device_limit - device_used,
      p_ip_limit - ip_used,
      p_app_limit - app_used
    ) - 1
  );
end $$;

-- Writes down what a call cost. After a failure the device gets its use back,
-- but the IP and whole-app counts stay, so failures can't be used as a loop.
create function public.finish_ai_call(
  p_kind text,
  p_device text,
  p_ok boolean,
  p_tokens_in int,
  p_tokens_out int
) returns void
language plpgsql set search_path = ''
as $$
begin
  insert into public.usage_daily as u
    (day, kind, calls, errors, tokens_in, tokens_out)
  values (
    public.utc_today(), p_kind, 1, case when p_ok then 0 else 1 end,
    p_tokens_in, p_tokens_out
  )
  on conflict (day, kind) do update set
    calls = u.calls + 1,
    errors = u.errors + excluded.errors,
    tokens_in = u.tokens_in + excluded.tokens_in,
    tokens_out = u.tokens_out + excluded.tokens_out;

  if not p_ok then
    -- No day here: the hash already belongs to one day, also after midnight.
    update public.quota_counters set used = greatest(used - 1, 0)
    where kind = p_kind and scope = 'device' and subject = p_device;
  end if;
end $$;

create function public.read_usage(p_kind text, p_device text, p_ip text)
returns jsonb
language sql stable set search_path = ''
as $$
  select jsonb_build_object(
    'aiEnabled', coalesce((select ai_enabled from public.app_settings), false),
    'device', coalesce(max(used) filter (where scope = 'device' and subject = p_device), 0),
    'ip', coalesce(max(used) filter (where scope = 'ip' and subject = p_ip), 0),
    'app', coalesce(max(used) filter (where scope = 'app'), 0)
  )
  from public.quota_counters
  where day = public.utc_today() and kind = p_kind
$$;

-- Postgres lets everyone run a new function, so close that door.
revoke execute on function
  public.utc_today(),
  public.consume_quota(text, text, text, int, int, int),
  public.finish_ai_call(text, text, boolean, int, int),
  public.read_usage(text, text, text)
from public, anon, authenticated;
grant execute on function
  public.utc_today(),
  public.consume_quota(text, text, text, int, int, int),
  public.finish_ai_call(text, text, boolean, int, int),
  public.read_usage(text, text, text)
to service_role;
