-- À coller dans Supabase > SQL Editor > Run
create table profiles (
  id uuid primary key references auth.users on delete cascade,
  name text not null, login text not null, avatar_url text, remind_time text
);
create table posts (
  id bigint generated always as identity primary key,
  user_id uuid not null references profiles(id) on delete cascade,
  day int not null check (day between 1 and 24),
  note text, photo_url text, created_at timestamptz default now(),
  unique (user_id, day)
);
create table likes (
  post_id bigint references posts(id) on delete cascade,
  user_id uuid references profiles(id) on delete cascade,
  primary key (post_id, user_id)
);
alter table profiles enable row level security;
alter table posts enable row level security;
alter table likes enable row level security;

create policy "voir profils" on profiles for select to authenticated using (true);
create policy "créer son profil" on profiles for insert to authenticated with check (id = auth.uid());
create policy "modifier son profil" on profiles for update to authenticated using (id = auth.uid());

create policy "voir posts" on posts for select to authenticated using (true);
create policy "créer ses posts" on posts for insert to authenticated with check (user_id = auth.uid());
create policy "supprimer ses posts" on posts for delete to authenticated using (user_id = auth.uid());

create policy "voir likes" on likes for select to authenticated using (true);
create policy "liker" on likes for insert to authenticated with check (user_id = auth.uid());
create policy "unliker" on likes for delete to authenticated using (user_id = auth.uid());

insert into storage.buckets (id, name, public) values ('photos', 'photos', true) on conflict do nothing;
create policy "envoyer ses photos" on storage.objects for insert to authenticated
  with check (bucket_id = 'photos' and (storage.foldername(name))[1] = auth.uid()::text);

-- Commentaires (ajout)
create table comments (
  id bigint generated always as identity primary key,
  post_id bigint not null references posts(id) on delete cascade,
  user_id uuid not null references profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 300),
  created_at timestamptz default now()
);
alter table comments enable row level security;
create policy "voir commentaires" on comments for select to authenticated using (true);
create policy "commenter" on comments for insert to authenticated with check (user_id = auth.uid());
create policy "supprimer ses commentaires" on comments for delete to authenticated using (user_id = auth.uid());

-- Réactions (emoji) et horodatage des réactions (ajout)
alter table likes add column emoji text not null default '❤️';
alter table likes add column created_at timestamptz default now();
-- Modifier ses propres posts (ajout)
create policy "modifier ses posts" on posts for update to authenticated using (user_id = auth.uid());
