-- "Report this answer". It holds the text of the answer and the reason, and
-- nothing about who sent it.

create table public.answer_reports (
  id bigint generated always as identity primary key,
  created_at timestamptz not null default now(),
  kind text not null check (kind in ('photo', 'chat')),
  reason text not null check (reason in ('wrong', 'harmful', 'other')),
  answer text not null check (char_length(answer) between 1 and 4000)
);

alter table public.answer_reports enable row level security;
revoke all on public.answer_reports from anon, authenticated;
grant select, insert, delete on public.answer_reports to service_role;

-- Reports are counted like AI uses, so a script can't fill the table.
alter table public.quota_counters
  drop constraint quota_counters_kind_check,
  add constraint quota_counters_kind_check
    check (kind in ('photo', 'chat', 'report'));

-- Same as before, with two changes: reports also work while the AI is off,
-- and reports older than 90 days are deleted here, where traffic passes.
create or replace function public.consume_quota(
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
  if p_kind <> 'report'
    and not coalesce((select ai_enabled from public.app_settings), false)
  then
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
  delete from public.answer_reports where created_at < now() - interval '90 days';

  return jsonb_build_object(
    'outcome', 'allowed',
    'left', least(
      p_device_limit - device_used,
      p_ip_limit - ip_used,
      p_app_limit - app_used
    ) - 1
  );
end $$;

create function public.save_report(
  p_kind text,
  p_reason text,
  p_answer text
) returns void
language sql set search_path = ''
as $$
  insert into public.answer_reports (kind, reason, answer)
  values (p_kind, p_reason, p_answer)
$$;

revoke execute on function public.save_report(text, text, text)
from public, anon, authenticated;
grant execute on function public.save_report(text, text, text)
to service_role;
