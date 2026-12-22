-- Domi · 0002: pago de prueba, pedidos pagados y herramientas de administración.
-- Ejecutar completo en Supabase > SQL Editor (una sola vez).

-- ============ Configuración general ============
create table configuracion (
  id           boolean primary key default true check (id),  -- una sola fila
  modo_pruebas boolean not null default true                  -- APAGAR antes de cobrar de verdad
);
insert into configuracion default values;
alter table configuracion enable row level security;
create policy config_leer on configuracion for select using (auth.uid() is not null);
create policy config_admin on configuracion for update using (es_admin());
grant select, update on configuracion to authenticated;

-- ============ Pedido pagado ============
alter table pedidos add column pagado boolean not null default false;

-- Los socios solo ven pedidos disponibles si ya están pagados.
drop policy pedidos_ver on pedidos;
create policy pedidos_ver on pedidos for select using (
  negocio_id = auth.uid() or socio_id = auth.uid() or es_admin()
  or (estado = 'buscando_socio' and pagado
      and exists (select 1 from socios where id = auth.uid() and estado = 'aprobado'))
);

-- Marca pagado cuando la pasarela aprueba (la usará también Wompi).
create or replace function marcar_pagado() returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.estado = 'aprobado' then
    update pedidos set pagado = true where id = new.pedido_id;
  end if;
  return new;
end $$;
create trigger pagos_marcar_pagado after insert or update of estado on pagos
  for each row execute function marcar_pagado();

-- Pago simulado: solo el negocio dueño del pedido y solo con modo_pruebas encendido.
create or replace function pagar_prueba(p_pedido uuid)
returns void language plpgsql security definer set search_path = public as $$
declare v_tarifa integer;
begin
  if not (select modo_pruebas from configuracion) then
    raise exception 'El pago de prueba está desactivado';
  end if;
  select tarifa into v_tarifa from pedidos
   where id = p_pedido and negocio_id = auth.uid() and not pagado and estado = 'buscando_socio';
  if v_tarifa is null then raise exception 'Pedido no válido o ya pagado'; end if;
  insert into pagos (pedido_id, pasarela, referencia, monto, estado)
  values (p_pedido, 'prueba', 'PRUEBA-' || p_pedido, v_tarifa, 'aprobado');
end $$;
revoke execute on function pagar_prueba(uuid) from public, anon;
grant execute on function pagar_prueba(uuid) to authenticated;

-- ============ Administración ============
-- Socios con nombre y teléfono, para el panel (RLS: solo el admin ve a todos).
create or replace view socios_admin with (security_invoker = true) as
  select s.*, p.nombre, p.telefono from socios s join perfiles p on p.id = s.id;
grant select on socios_admin to authenticated;

create or replace function admin_estado_socio(p_socio uuid, p_estado estado_socio)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not es_admin() then raise exception 'Solo administradores'; end if;
  update socios set estado = p_estado,
         aprobado_en = case when p_estado = 'aprobado' then coalesce(aprobado_en, now()) else aprobado_en end
   where id = p_socio;
end $$;
revoke execute on function admin_estado_socio(uuid, estado_socio) from public, anon;
grant execute on function admin_estado_socio(uuid, estado_socio) to authenticated;

-- Convertir una cuenta en administrador (ejecutar a mano en el SQL Editor, no desde la app):
--   select hacer_admin('correo@ejemplo.com', 'Tu nombre');
create or replace function hacer_admin(p_correo text, p_nombre text)
returns void language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  select id into v_id from auth.users where lower(email) = lower(p_correo);
  if v_id is null then raise exception 'No existe una cuenta con ese correo'; end if;
  insert into perfiles (id, rol, nombre, telefono) values (v_id, 'admin', p_nombre, '')
  on conflict (id) do update set rol = 'admin';
end $$;
revoke execute on function hacer_admin(text, text) from public, anon, authenticated;

-- Seguimiento: añade si está pagado y destino para el reloj de llegada.
drop function seguimiento(text);
create or replace function seguimiento(p_token text)
returns table (estado estado_pedido, destino text, socio_nombre text,
               lat double precision, lng double precision, actualizado timestamptz,
               destino_lat double precision, destino_lng double precision,
               recogida_lat double precision, recogida_lng double precision)
language sql security definer set search_path = public stable as $$
  select p.estado, p.destino_direccion, split_part(pf.nombre, ' ', 1), u.lat, u.lng, u.registrado_en,
         p.destino_lat, p.destino_lng, p.recogida_lat, p.recogida_lng
    from pedidos p
    left join perfiles pf on pf.id = p.socio_id
    left join lateral (select lat, lng, registrado_en from ubicaciones
                        where pedido_id = p.id order by registrado_en desc limit 1) u on true
   where p.token_seguimiento = p_token;
$$;
grant execute on function seguimiento(text) to anon, authenticated;
