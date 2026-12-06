-- AST Store : rappel « Laisse ton avis » 3 jours après la livraison (06/12/2026, déjà lancé).
-- Chaque jour à 17 h 20 (pg_cron « avis-rappel ») : commandes « Livrée » depuis 3 à 10 jours, pas encore relancées,
-- dont le client n'a pas déjà laissé d'avis depuis la livraison → e-mail (si la commande a un e-mail) + notification
-- (compte du client et téléphones qui suivent ce numéro). Une seule fois par commande (table review_asks).
create table if not exists public.review_asks (
  order_id bigint primary key references public.orders(id) on delete cascade,
  at timestamptz not null default now()
);
alter table public.review_asks enable row level security;
revoke all on public.review_asks from anon, authenticated;

create or replace function public.review_remind() returns int
language plpgsql security definer set search_path = public as $$
declare o record; n int := 0; pr text; grev text; html text; lien text;
begin
  select d->'cfg'->>'grev' into grev from public.catalog where id = 0;
  if grev !~ '^https://(g\.page|www\.google\.[a-z.]+|google\.[a-z.]+|search\.google\.com|maps\.app\.goo\.gl|goo\.gl)/' then grev := null; end if;
  for o in
    select x.*, (select max((s->>'at')::timestamptz) from jsonb_array_elements(coalesce(x.steps, '[]'::jsonb)) s where s->>'s' = 'Livrée') as liv
    from public.orders x
    where x.status = 'Livrée' and not exists (select 1 from public.review_asks a where a.order_id = x.id)
    order by x.id limit 40
  loop
    continue when o.liv is null or o.liv > now() - interval '3 days' or o.liv < now() - interval '10 days';
    continue when o.user_id is not null and exists (select 1 from public.reviews r where r.user_id = o.user_id and r.created_at >= o.liv);
    insert into public.review_asks(order_id) values (o.id) on conflict do nothing;
    pr := nullif(replace(replace(split_part(trim(coalesce(o.name, '')), ' ', 1), '<', ''), '&', ''), '');
    lien := 'https://ast-store.com/#suivi=' || o.ref;
    begin
      if o.email is not null and public.mail_left() > 10 then
        html := public.tx_html(
          'Tout se passe bien' || coalesce(' ' || pr, '') || ' ?',
          'Tu as reçu ta commande <b>' || o.ref || '</b> il y a quelques jours. Ton avis aide les autres gamers du Mali à bien choisir, et il nous aide à nous améliorer.'
          || '<br><br>Ça prend 30 secondes : une note, quelques mots, et si tu veux une photo de ton setup 📷'
          || case when grev is not null then '<br><br>Tu peux aussi nous laisser un avis sur Google : <a href="' || grev || '">donner mon avis Google</a>.' else '' end,
          'Donner mon avis', lien);
        perform public.mail_send(o.email, 'Ton avis sur ta commande ' || o.ref || ' ⭐', html, 'avis-rappel');
      end if;
      perform public.push_send('⭐ Tu es content de ta commande ?', 'Laisse un avis en 30 secondes sur ta commande ' || o.ref || ', ça aide les autres gamers.', lien, o.user_id, o.ref);
    exception when others then null;
    end;
    n := n + 1;
  end loop;
  return n;
end $$;
revoke all on function public.review_remind() from public, anon, authenticated;

select cron.unschedule('avis-rappel') where exists (select 1 from cron.job where jobname = 'avis-rappel');
select cron.schedule('avis-rappel', '20 17 * * *', 'select public.review_remind()');
