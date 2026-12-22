-- Domi · 0005: verificación de socios y negocios (se puede ejecutar más de una vez).
-- Datos personales (cédula, fotos, referencias) privados: solo los ve su dueño y administración.
-- Tratamiento de datos según Ley 1581 de 2012: se guarda la autorización con fecha.

-- ===== Ajustes =====
alter table configuracion add column if not exists exigir_whatsapp boolean not null default false;
  -- encender cuando la verificación por WhatsApp esté conectada

-- ===== WhatsApp verificado (solo lo marca el servidor) =====
alter table perfiles add column if not exists telefono_verificado boolean not null default false;
alter table perfiles add column if not exists telefono_verificado_en timestamptz;
-- (sin GRANT de update: el usuario no puede marcarse verificado)

create table if not exists codigos_whatsapp (
  perfil_id uuid primary key references perfiles(id) on delete cascade,
  codigo    text not null,
  expira    timestamptz not null,
  intentos  int not null default 0,
  creado_en timestamptz not null default now()
);
alter table codigos_whatsapp enable row level security;  -- sin políticas: nadie lo lee por la API

-- Lo llama SOLO el servidor (función "enviar-codigo-whatsapp" con service_role):
-- crea el código y devuelve el teléfono al que se enviará. Máximo un código por minuto.
create or replace function crear_codigo_whatsapp(p_perfil uuid)
returns table (codigo text, telefono text) language plpgsql security definer set search_path = public as $$
declare v text := lpad((floor(random() * 1000000))::int::text, 6, '0');
begin
  if exists (select 1 from codigos_whatsapp c where c.perfil_id = p_perfil
             and c.creado_en > now() - interval '60 seconds') then
    raise exception 'Espera un minuto para pedir otro código';
  end if;
  insert into codigos_whatsapp (perfil_id, codigo, expira) values (p_perfil, v, now() + interval '10 minutes')
  on conflict (perfil_id) do update
    set codigo = excluded.codigo, expira = excluded.expira, intentos = 0, creado_en = now();
  return query select v, p.telefono from perfiles p where p.id = p_perfil;
end $$;
revoke execute on function crear_codigo_whatsapp(uuid) from public, anon, authenticated;

-- El usuario escribe el código que le llegó. Máximo 5 intentos por código.
create or replace function verificar_codigo_whatsapp(p_codigo text)
returns boolean language plpgsql security definer set search_path = public as $$
declare c codigos_whatsapp;
begin
  select * into c from codigos_whatsapp where perfil_id = auth.uid();
  if c.perfil_id is null or c.expira < now() then raise exception 'El código venció. Pide uno nuevo'; end if;
  if c.intentos >= 5 then raise exception 'Demasiados intentos. Pide un código nuevo'; end if;
  if c.codigo <> trim(p_codigo) then
    update codigos_whatsapp set intentos = intentos + 1 where perfil_id = auth.uid();
    return false;
  end if;
  update perfiles set telefono_verificado = true, telefono_verificado_en = now() where id = auth.uid();
  delete from codigos_whatsapp where perfil_id = auth.uid();
  return true;
end $$;
revoke execute on function verificar_codigo_whatsapp(text) from public, anon;
grant execute on function verificar_codigo_whatsapp(text) to authenticated;

-- Si cambia el teléfono, deja de estar verificado.
create or replace function telefono_cambiado() returns trigger language plpgsql as $$
begin
  if new.telefono is distinct from old.telefono then new.telefono_verificado := false; end if;
  return new;
end $$;
drop trigger if exists perfiles_telefono_cambiado on perfiles;
create trigger perfiles_telefono_cambiado before update of telefono on perfiles
  for each row execute function telefono_cambiado();

-- ===== Datos de verificación del socio (los llena el socio) =====
create table if not exists verificacion_socio (
  socio_id        uuid primary key references socios(id) on delete cascade,
  fecha_nacimiento date not null,
  direccion       text not null,
  barrio          text not null,
  cedula_frente   text not null,   -- ruta en el almacenamiento privado "documentos"
  cedula_reverso  text not null,
  selfie          text not null,   -- foto del socio sosteniendo su cédula
  referencias     jsonb not null,  -- [{nombre, telefono, relacion}], mínimo 2
  acepta_datos    boolean not null check (acepta_datos),
  acepta_datos_en timestamptz not null default now(),
  enviado_en      timestamptz not null default now(),
  check (jsonb_typeof(referencias) = 'array' and jsonb_array_length(referencias) >= 2)
);
alter table verificacion_socio enable row level security;
drop policy if exists verif_ver on verificacion_socio;
create policy verif_ver on verificacion_socio for select using (socio_id = auth.uid() or es_admin());
drop policy if exists verif_crear on verificacion_socio;
create policy verif_crear on verificacion_socio for insert with check (
  socio_id = auth.uid() and exists (select 1 from socios where id = auth.uid() and estado = 'pendiente'));
drop policy if exists verif_corregir on verificacion_socio;
create policy verif_corregir on verificacion_socio for update
  using (socio_id = auth.uid() and exists (select 1 from socios where id = auth.uid() and estado = 'pendiente'))
  with check (socio_id = auth.uid());
grant select on verificacion_socio to authenticated;
grant insert (socio_id, fecha_nacimiento, direccion, barrio, cedula_frente, cedula_reverso, selfie,
              referencias, acepta_datos) on verificacion_socio to authenticated;
grant update (fecha_nacimiento, direccion, barrio, cedula_frente, cedula_reverso, selfie, referencias)
  on verificacion_socio to authenticated;

-- ===== Revisión de administración (el socio no la ve) =====
create table if not exists revision_socio (
  socio_id         uuid primary key references socios(id) on delete cascade,
  chk_cedula       boolean not null default false,  -- foto de cédula legible y coincide con los datos
  chk_selfie       boolean not null default false,  -- la persona de la selfie es la de la cédula
  chk_referencias  boolean not null default false,  -- se llamó y confirmó a las referencias
  chk_antecedentes boolean not null default false,  -- consulta en Policía y Procuraduría sin pendientes
  chk_entrevista   boolean not null default false,  -- entrevista o reunión en persona
  chk_contrato     boolean not null default false,  -- firmó el contrato de comodato de la patineta
  notas            text,
  revisado_por     uuid references perfiles(id),
  actualizado_en   timestamptz not null default now()
);
alter table revision_socio enable row level security;
drop policy if exists revision_admin on revision_socio;
create policy revision_admin on revision_socio for all using (es_admin()) with check (es_admin());
grant select, insert, update on revision_socio to authenticated;

-- Aprobar exige la revisión completa (y WhatsApp verificado si está activado).
create or replace function admin_estado_socio(p_socio uuid, p_estado estado_socio)
returns void language plpgsql security definer set search_path = public as $$
declare r revision_socio;
begin
  if not es_admin() then raise exception 'Solo administradores'; end if;
  if p_estado = 'aprobado' then
    select * into r from revision_socio where socio_id = p_socio;
    if r.socio_id is null or not (r.chk_cedula and r.chk_selfie and r.chk_referencias
        and r.chk_antecedentes and r.chk_entrevista and r.chk_contrato) then
      raise exception 'Completa toda la lista de verificación antes de aprobar';
    end if;
    if not exists (select 1 from verificacion_socio where socio_id = p_socio) then
      raise exception 'El socio no ha enviado sus documentos';
    end if;
    if (select exigir_whatsapp from configuracion)
       and not (select telefono_verificado from perfiles where id = p_socio) then
      raise exception 'El socio no ha confirmado su WhatsApp';
    end if;
  end if;
  update socios set estado = p_estado,
         aprobado_en = case when p_estado = 'aprobado' then coalesce(aprobado_en, now()) else aprobado_en end
   where id = p_socio;
end $$;

create or replace view socios_admin with (security_invoker = true) as
  select s.*, p.nombre, p.telefono, p.telefono_verificado,
         (v.socio_id is not null) as documentos_enviados
    from socios s join perfiles p on p.id = s.id
    left join verificacion_socio v on v.socio_id = s.id;
grant select on socios_admin to authenticated;

-- ===== Negocio: documento y autorización de datos =====
alter table negocios add column if not exists documento_representante text;
alter table negocios add column if not exists acepta_datos boolean not null default false;
alter table negocios add column if not exists acepta_datos_en timestamptz;
grant insert (documento_representante, acepta_datos, acepta_datos_en) on negocios to authenticated;
grant update (documento_representante, acepta_datos, acepta_datos_en) on negocios to authenticated;

-- Publicar pedidos exige WhatsApp verificado cuando el ajuste está activado.
drop policy if exists pedidos_negocio_crea on pedidos;
create policy pedidos_negocio_crea on pedidos for insert with check (
  negocio_id = auth.uid()
  and (not (select exigir_whatsapp from configuracion)
       or (select telefono_verificado from perfiles where id = auth.uid()))
);

-- ===== Almacenamiento privado de documentos =====
insert into storage.buckets (id, name, public) values ('documentos', 'documentos', false)
on conflict (id) do nothing;
-- Cada usuario sube solo a su carpeta (documentos/<su id>/...). Lee lo suyo; admin lee todo.
drop policy if exists docs_subir on storage.objects;
create policy docs_subir on storage.objects for insert to authenticated
  with check (bucket_id = 'documentos' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists docs_reemplazar on storage.objects;
create policy docs_reemplazar on storage.objects for update to authenticated
  using (bucket_id = 'documentos' and (storage.foldername(name))[1] = auth.uid()::text);
drop policy if exists docs_ver on storage.objects;
create policy docs_ver on storage.objects for select to authenticated
  using (bucket_id = 'documentos' and ((storage.foldername(name))[1] = auth.uid()::text or es_admin()));
