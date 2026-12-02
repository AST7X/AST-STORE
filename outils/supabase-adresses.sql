-- Carnet d'adresses du client (déjà lancé le 02/12/2026).
-- Chaque compte garde ses adresses de livraison (Maison, Bureau…) dans user_data.adrs :
-- liste de {id, lb, ville, adr, tel, nom, note}. Les invités les gardent sur leur appareil (localStorage mg_guest).
alter table public.user_data add column if not exists adrs jsonb not null default '[]'::jsonb;
