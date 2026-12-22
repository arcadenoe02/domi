-- Domi · 0003: cierra permisos que permitían a un usuario hacerse admin,
-- autoaprobarse como socio o crear pedidos ya pagados/entregados.
-- Ejecutar completo en Supabase > SQL Editor (después de 0001; da igual si 0002 ya corrió).

-- ===== Perfiles: nadie puede darse rol admin ni cambiar su rol =====
drop policy if exists perfil_propio on perfiles;
create policy perfil_ver on perfiles for select using (id = auth.uid() or es_admin());
create policy perfil_crear on perfiles for insert
  with check (id = auth.uid() and rol in ('negocio', 'socio'));
create policy perfil_editar on perfiles for update
  using (id = auth.uid() or es_admin()) with check (id = auth.uid() or es_admin());
revoke insert, update on perfiles from authenticated, anon;
grant insert (id, rol, nombre, telefono) on perfiles to authenticated;
grant update (nombre, telefono) on perfiles to authenticated;   -- el rol no se puede cambiar

-- ===== Socios: al registrarse solo se envía cédula; estado, puntaje y patineta los pone Domi =====
revoke insert, update on socios from authenticated, anon;
grant insert (id, documento) on socios to authenticated;
-- (aprobar/suspender va por admin_estado_socio, que verifica es_admin)

-- ===== Pedidos: el negocio solo llena los datos del formulario =====
-- estado, socio, tarifa, pagado y fechas los controla la base.
revoke insert, update on pedidos from authenticated, anon;
grant insert (negocio_id, recogida_direccion, recogida_lat, recogida_lng,
              destino_direccion, destino_lat, destino_lng,
              destinatario_nombre, destinatario_telefono, nota, metros_ruta)
  on pedidos to authenticated;

-- ===== Ubicaciones: solo insertar la propia =====
revoke update, delete on ubicaciones from authenticated, anon;

-- ===== Funciones internas: no invocables por la API =====
revoke execute on function fijar_tarifa(), crear_codigo() from public, anon, authenticated;
do $$ begin
  revoke execute on function marcar_pagado() from public, anon, authenticated;
exception when undefined_function then null; end $$;
do $$ begin
  revoke execute on function hacer_admin(text, text) from public, anon, authenticated;
exception when undefined_function then null; end $$;
