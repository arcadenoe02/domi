-- Domi · 0007: carné digital del socio (se puede ejecutar más de una vez).
-- El QR abre domi-7d0eb.web.app/carne/TOKEN, que confirma si el socio está activo.
-- No muestra cédula, teléfono ni dirección, y el token no permite recorrer la lista de socios.

create sequence if not exists socios_numero_seq;
grant usage on sequence socios_numero_seq to authenticated;
alter table socios add column if not exists numero integer;
alter table socios alter column numero set default nextval('socios_numero_seq');
update socios set numero = nextval('socios_numero_seq') where numero is null;
alter table socios add column if not exists token_carne text;
update socios set token_carne = encode(gen_random_bytes(16), 'hex') where token_carne is null;
alter table socios alter column token_carne set default encode(gen_random_bytes(16), 'hex');
do $$ begin
  alter table socios add constraint socios_token_carne_unico unique (token_carne);
exception when duplicate_table or duplicate_object then null; end $$;
alter table socios add column if not exists foto_carne boolean not null default false;

-- Foto del carné: almacenamiento público, con nombre = token (imposible de adivinar).
insert into storage.buckets (id, name, public) values ('carnes', 'carnes', true)
on conflict (id) do nothing;
drop policy if exists carne_subir on storage.objects;
create policy carne_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'carnes'
    and name = (select token_carne from socios where id = auth.uid()) || '.jpg');
drop policy if exists carne_reemplazar on storage.objects;
create policy carne_reemplazar on storage.objects for update to authenticated
  using (bucket_id = 'carnes'
    and name = (select token_carne from socios where id = auth.uid()) || '.jpg');
-- (sin política de lectura: nadie puede listar el bucket; la foto se abre solo con su enlace)

create or replace function marcar_foto_carne()
returns void language sql security definer set search_path = public as $$
  update socios set foto_carne = true where id = auth.uid();
$$;
revoke execute on function marcar_foto_carne() from public, anon;
grant execute on function marcar_foto_carne() to authenticated;

-- Verificación pública del carné (sin sesión).
create or replace function verificar_carne(p_token text)
returns table (nombre text, numero integer, estado estado_socio, activo boolean,
               foto boolean, puntaje numeric, desde timestamptz)
language sql security definer set search_path = public stable as $$
  select -- "Ana R." : primer nombre e inicial del apellido
         split_part(p.nombre, ' ', 1) ||
           case when split_part(p.nombre, ' ', 2) <> '' then ' ' || left(split_part(p.nombre, ' ', 2), 1) || '.' else '' end,
         s.numero, s.estado, s.estado = 'aprobado', s.foto_carne, s.puntaje, s.aprobado_en
    from socios s join perfiles p on p.id = s.id
   where s.token_carne = p_token and length(p_token) = 32;
$$;
revoke execute on function verificar_carne(text) from public;
grant execute on function verificar_carne(text) to anon, authenticated;
