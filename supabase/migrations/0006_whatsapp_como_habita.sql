-- Domi · 0006: confirmar WhatsApp como en habita (se puede ejecutar más de una vez).
-- Cada usuario tiene un código; lo envía por WhatsApp al número de Domi desde su celular
-- y administración, al recibirlo desde el número registrado, toca "Recibí el código".

alter table configuracion add column if not exists whatsapp_domi text;

alter table perfiles add column if not exists codigo_whatsapp text;
update perfiles set codigo_whatsapp = lpad((floor(random() * 1000000))::int::text, 6, '0')
 where codigo_whatsapp is null;

-- Código nuevo al registrarse o al cambiar de teléfono (y deja de estar verificado).
create or replace function perfil_codigo_whatsapp() returns trigger language plpgsql as $$
begin
  if tg_op = 'INSERT' or new.telefono is distinct from old.telefono then
    new.codigo_whatsapp := lpad((floor(random() * 1000000))::int::text, 6, '0');
    if tg_op = 'UPDATE' then new.telefono_verificado := false; end if;
  end if;
  return new;
end $$;
drop trigger if exists perfiles_telefono_cambiado on perfiles;
drop trigger if exists perfiles_codigo_whatsapp on perfiles;
create trigger perfiles_codigo_whatsapp before insert or update of telefono on perfiles
  for each row execute function perfil_codigo_whatsapp();
-- (codigo_whatsapp no tiene GRANT de insert/update: el usuario no lo puede elegir)

-- Administración confirma que recibió el código desde el número registrado.
create or replace function admin_confirmar_whatsapp(p_perfil uuid, p_confirmado boolean default true)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not es_admin() then raise exception 'Solo administradores'; end if;
  update perfiles set telefono_verificado = p_confirmado,
         telefono_verificado_en = case when p_confirmado then now() end
   where id = p_perfil;
end $$;
revoke execute on function admin_confirmar_whatsapp(uuid, boolean) from public, anon;
grant execute on function admin_confirmar_whatsapp(uuid, boolean) to authenticated;

-- Ya no se usa el envío automático por Meta.
drop function if exists crear_codigo_whatsapp(uuid);
drop function if exists verificar_codigo_whatsapp(text);
drop function if exists telefono_cambiado();
drop table if exists codigos_whatsapp;

-- Lista para administración: cuentas con WhatsApp por confirmar.
create or replace view whatsapp_por_confirmar with (security_invoker = true) as
  select p.id, p.rol, p.nombre, p.telefono, p.codigo_whatsapp, p.creado_en
    from perfiles p
   where not p.telefono_verificado and p.rol in ('negocio', 'socio');
grant select on whatsapp_por_confirmar to authenticated;

-- El panel de socios muestra el código esperado.
create or replace view socios_admin with (security_invoker = true) as
  select s.*, p.nombre, p.telefono, p.telefono_verificado,
         (v.socio_id is not null) as documentos_enviados, p.codigo_whatsapp
    from socios s join perfiles p on p.id = s.id
    left join verificacion_socio v on v.socio_id = s.id;
grant select on socios_admin to authenticated;
