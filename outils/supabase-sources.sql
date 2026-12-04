-- AST Store : d'où viennent les visiteurs (TikTok, Instagram, WhatsApp, Google…) et lesquels commandent (lancé le 04/12/2026)
-- Le site envoie la source une fois par visite (src_add) et l'écrit dans la commande (orders.src).
-- Liens conseillés dans les bios : https://ast-store.com/?src=tiktok , ?src=instagram , ?src=facebook , ?src=snapchat
-- Les emails de la boutique ajoutent ?src=email tout seuls (mail_send).

create table if not exists public.visit_sources (
  day date not null default current_date,
  src text not null,
  visits int not null default 0,
  primary key (day, src)
);
alter table public.visit_sources enable row level security;

alter table public.orders add column if not exists src text;

create or replace function public.src_norm(s text) returns text language sql immutable as $$
  select case when lower(coalesce(s, '')) in ('tiktok','instagram','facebook','whatsapp','snapchat','youtube','x','google','email','partage','autre','direct')
              then lower(s) else 'autre' end $$;

create or replace function public.src_add(s text) returns void
language plpgsql security definer set search_path = public as $$
begin
  insert into visit_sources(day, src, visits) values (current_date, public.src_norm(s), 1)
  on conflict (day, src) do update set visits = visit_sources.visits + 1;
end $$;
revoke all on function public.src_add(text) from public;
grant execute on function public.src_add(text) to anon, authenticated;

create or replace function public.src_stats(d1 date, d2 date) returns table(src text, visits bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.is_admin() then raise exception 'réservé au gérant'; end if;
  return query select v.src, sum(v.visits)::bigint from visit_sources v where v.day between d1 and d2 group by v.src order by 2 desc;
end $$;
revoke all on function public.src_stats(date, date) from public;
grant execute on function public.src_stats(date, date) to authenticated;

-- Le site écrit la source dans la commande : on ne garde que les valeurs connues
create or replace function public.orders_src_clean() returns trigger language plpgsql as $$
begin new.src := case when new.src is null then null else public.src_norm(new.src) end; return new; end $$;
drop trigger if exists orders_src_clean on public.orders;
create trigger orders_src_clean before insert on public.orders for each row execute function public.orders_src_clean();

-- Emails : les liens vers la boutique portent ?src=email
create or replace function public.mail_src(html text) returns text language sql immutable as $$
  select regexp_replace(html, 'href="https://ast-store\.com/(#[^"]*)?"', 'href="https://ast-store.com/?src=email\1"', 'g') $$;

create or replace function public.mail_send(dest text, sujet text, html text, tag text default 'site', unsub text default null)
returns void language plpgsql security definer set search_path = public as $$
declare rk text; bk text; s text; h jsonb;
begin
  html := public.mail_src(html);
  select decrypted_secret into rk from vault.decrypted_secrets where name = 'resend_api_key';
  select decrypted_secret into bk from vault.decrypted_secrets where name = 'brevo_api_key';
  select decrypted_secret into s from vault.decrypted_secrets where name = 'nl_sender';
  h := case when unsub is null then '{}'::jsonb else jsonb_build_object('List-Unsubscribe', '<' || unsub || '>') end;
  if coalesce(rk, '') <> '' then
    perform net.http_post(
      url := 'https://api.resend.com/emails',
      headers := jsonb_build_object('Authorization', 'Bearer ' || rk, 'Content-Type', 'application/json'),
      body := jsonb_build_object(
        'from', 'AST Store <' || coalesce(nullif(s, ''), 'onboarding@resend.dev') || '>',
        'to', jsonb_build_array(dest), 'subject', sujet, 'html', html, 'headers', h,
        'tags', jsonb_build_array(jsonb_build_object('name', 'type', 'value', tag))));
  elsif coalesce(bk, '') <> '' and coalesce(s, '') <> '' then
    perform net.http_post(
      url := 'https://api.brevo.com/v3/smtp/email',
      headers := jsonb_build_object('api-key', bk, 'Content-Type', 'application/json', 'Accept', 'application/json'),
      body := jsonb_build_object(
        'sender', jsonb_build_object('name', 'AST Store', 'email', s),
        'to', jsonb_build_array(jsonb_build_object('email', dest)),
        'subject', sujet, 'htmlContent', html, 'tags', jsonb_build_array(tag), 'headers', h));
  else
    return;
  end if;
  insert into public.mail_log(tag) values (tag);
end $$;
revoke all on function public.mail_send(text, text, text, text, text) from public, anon, authenticated;
