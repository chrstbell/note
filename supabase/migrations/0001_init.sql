-- Note app: initial schema, Row Level Security and the private image bucket.
--
-- Run this in the Supabase SQL editor (or `supabase db push`). Every table is
-- scoped to the signed-in user through RLS; `user_id` always equals auth.uid().
-- Timestamps are Unix epoch milliseconds (bigint), matching the Flutter client.
-- Deletes are soft (tombstones): `deleted = true`.

-- ---------------------------------------------------------------------------
-- Tables
-- ---------------------------------------------------------------------------

create table if not exists public.folders (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  color text not null default 'lime',
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create table if not exists public.labels (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  name text not null,
  color text not null default 'lime',
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create table if not exists public.notes (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  folder_id uuid,
  title text not null default '',
  body_delta text not null default '[]',
  body_plain text not null default '',
  color text not null default 'default',
  pinned boolean not null default false,
  archived boolean not null default false,
  trashed_at bigint,
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false,
  reminder_enabled boolean not null default false,
  reminder_at bigint,
  reminder_unit text,
  reminder_interval integer,
  reminder_done_until bigint,
  google_event_id text,
  google_dirty boolean not null default false
);

create table if not exists public.checklist_items (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  note_id uuid not null,
  text text not null default '',
  checked boolean not null default false,
  sort_order integer not null default 0,
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create table if not exists public.note_images (
  id uuid primary key,
  user_id uuid not null references auth.users (id) on delete cascade,
  note_id uuid not null,
  remote_path text,
  sort_order integer not null default 0,
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false
);

create table if not exists public.note_labels (
  note_id uuid not null,
  label_id uuid not null,
  user_id uuid not null references auth.users (id) on delete cascade,
  created_at bigint not null,
  updated_at bigint not null,
  deleted boolean not null default false,
  primary key (note_id, label_id)
);

-- Pull queries page by (updated_at, id); these indexes keep them fast.
create index if not exists folders_user_updated_idx on public.folders (user_id, updated_at, id);
create index if not exists labels_user_updated_idx on public.labels (user_id, updated_at, id);
create index if not exists notes_user_updated_idx on public.notes (user_id, updated_at, id);
create index if not exists notes_user_folder_idx on public.notes (user_id, folder_id);
create index if not exists checklist_items_user_updated_idx
  on public.checklist_items (user_id, updated_at, note_id, id);
create index if not exists checklist_items_note_idx on public.checklist_items (note_id);
create index if not exists note_images_user_updated_idx
  on public.note_images (user_id, updated_at, note_id, id);
create index if not exists note_images_note_idx on public.note_images (note_id);
create index if not exists note_labels_user_updated_idx
  on public.note_labels (user_id, updated_at, note_id, label_id);

-- ---------------------------------------------------------------------------
-- Row Level Security
-- ---------------------------------------------------------------------------

alter table public.folders enable row level security;
alter table public.labels enable row level security;
alter table public.notes enable row level security;
alter table public.checklist_items enable row level security;
alter table public.note_images enable row level security;
alter table public.note_labels enable row level security;

-- Each user can only read and change rows they own.
do $$
declare
  t text;
begin
  foreach t in array array[
    'folders', 'labels', 'notes', 'checklist_items', 'note_images', 'note_labels'
  ]
  loop
    execute format('drop policy if exists "%s_select_own" on public.%I', t, t);
    execute format('drop policy if exists "%s_insert_own" on public.%I', t, t);
    execute format('drop policy if exists "%s_update_own" on public.%I', t, t);
    execute format('drop policy if exists "%s_delete_own" on public.%I', t, t);

    execute format(
      'create policy "%s_select_own" on public.%I for select to authenticated using ((select auth.uid()) = user_id)',
      t, t
    );
    execute format(
      'create policy "%s_insert_own" on public.%I for insert to authenticated with check ((select auth.uid()) = user_id)',
      t, t
    );
    execute format(
      'create policy "%s_update_own" on public.%I for update to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id)',
      t, t
    );
    execute format(
      'create policy "%s_delete_own" on public.%I for delete to authenticated using ((select auth.uid()) = user_id)',
      t, t
    );
  end loop;
end
$$;

-- ---------------------------------------------------------------------------
-- Private image bucket: note-images/<user_id>/<image_id>.<ext>
-- ---------------------------------------------------------------------------

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values (
  'note-images',
  'note-images',
  false,
  10485760,
  array['image/jpeg', 'image/png', 'image/webp', 'image/gif', 'image/heic', 'image/heif']
)
on conflict (id) do update
  set public = excluded.public,
      file_size_limit = excluded.file_size_limit,
      allowed_mime_types = excluded.allowed_mime_types;

-- Objects are readable and writable only by the user whose id is the first
-- folder in the object path.
drop policy if exists "note_images_select_own" on storage.objects;
drop policy if exists "note_images_insert_own" on storage.objects;
drop policy if exists "note_images_update_own" on storage.objects;
drop policy if exists "note_images_delete_own" on storage.objects;

create policy "note_images_select_own" on storage.objects
  for select to authenticated
  using (bucket_id = 'note-images' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "note_images_insert_own" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'note-images' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "note_images_update_own" on storage.objects
  for update to authenticated
  using (bucket_id = 'note-images' and (storage.foldername(name))[1] = (select auth.uid())::text)
  with check (bucket_id = 'note-images' and (storage.foldername(name))[1] = (select auth.uid())::text);

create policy "note_images_delete_own" on storage.objects
  for delete to authenticated
  using (bucket_id = 'note-images' and (storage.foldername(name))[1] = (select auth.uid())::text);
