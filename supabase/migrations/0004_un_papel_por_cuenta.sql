-- Domi · 0004 (se puede ejecutar más de una vez): cada cuenta tiene un solo papel.
-- Solo una cuenta con perfil 'socio' puede registrarse como socio, y solo una 'negocio' como negocio.
-- También borra registros de socio/negocio que quedaron creados con una cuenta de otro papel
-- (pasó en las pruebas al registrarse como socio con la sesión del negocio o del admin abierta).

drop policy if exists socio_registro on socios;
create policy socio_registro on socios for insert with check (
  id = auth.uid() and estado = 'pendiente'
  and exists (select 1 from perfiles where id = auth.uid() and rol = 'socio')
);

drop policy if exists negocio_propio on negocios;
drop policy if exists negocio_ver_editar on negocios;
create policy negocio_ver_editar on negocios for select using (id = auth.uid() or es_admin());
drop policy if exists negocio_crear on negocios;
create policy negocio_crear on negocios for insert with check (
  id = auth.uid() and exists (select 1 from perfiles where id = auth.uid() and rol = 'negocio')
);
drop policy if exists negocio_actualizar on negocios;
create policy negocio_actualizar on negocios for update
  using (id = auth.uid() or es_admin()) with check (id = auth.uid() or es_admin());

-- Limpieza de registros cruzados (solo los que no tienen pedidos asociados).
delete from socios s
 where not exists (select 1 from perfiles p where p.id = s.id and p.rol = 'socio')
   and not exists (select 1 from pedidos d where d.socio_id = s.id);
delete from negocios n
 where not exists (select 1 from perfiles p where p.id = n.id and p.rol = 'negocio')
   and not exists (select 1 from pedidos d where d.negocio_id = n.id);
