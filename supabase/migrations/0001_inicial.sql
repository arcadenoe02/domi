-- Domi · Base de datos inicial (Supabase / PostgreSQL)
-- Fase 1 (piloto San José del Guaviare): negocios, socios, pedidos, seguimiento, liquidación diaria.
-- Ejecutar en Supabase > SQL Editor, o con `supabase db push`.

create extension if not exists pgcrypto;

-- ============ Tipos ============
create type rol_usuario   as enum ('negocio', 'socio', 'admin');
create type estado_socio  as enum ('pendiente', 'aprobado', 'suspendido');
create type estado_pedido as enum (
  'buscando_socio',   -- publicado y pagado, esperando "Yo lo llevo"
  'asignado',         -- un socio lo aceptó, va a recoger
  'recogido',         -- el socio ya tiene el paquete
  'entregado',        -- cerrado con el código del cliente
  'cancelado'
);
create type estado_pago   as enum ('pendiente', 'aprobado', 'rechazado', 'reembolsado');

-- ============ Perfiles (uno por usuario de Supabase Auth) ============
create table perfiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  rol         rol_usuario not null,
  nombre      text not null,
  telefono    text not null,
  creado_en   timestamptz not null default now()
);

create table negocios (
  id             uuid primary key references perfiles(id) on delete cascade,
  nombre_negocio text not null,
  nit            text,
  direccion      text not null,
  lat            double precision not null,
  lng            double precision not null
);

create table socios (
  id               uuid primary key references perfiles(id) on delete cascade,
  documento        text not null unique,
  estado           estado_socio not null default 'pendiente',
  puntaje          numeric(5,2) not null default 100 check (puntaje between 0 and 100),
  patineta_codigo  text,                 -- patineta en comodato asignada
  conectado        boolean not null default false,
  ultima_lat       double precision,
  ultima_lng       double precision,
  ultima_ubicacion timestamptz,
  aprobado_en      timestamptz
);

-- ============ Tarifa ============
-- $3.000 + $0,80 por metro de ruta, redondeado hacia arriba a la centena.
create or replace function calcular_tarifa(metros integer)
returns integer language sql immutable as $$
  select (ceil((3000 + 0.80 * greatest(metros, 0)) / 100.0) * 100)::integer;
$$;

-- ============ Pedidos ============
create table pedidos (
  id                 uuid primary key default gen_random_uuid(),
  negocio_id         uuid not null references negocios(id),
  socio_id           uuid references socios(id),
  estado             estado_pedido not null default 'buscando_socio',

  recogida_direccion text not null,
  recogida_lat       double precision not null,
  recogida_lng       double precision not null,
  destino_direccion  text not null,
  destino_lat        double precision not null,
  destino_lng        double precision not null,
  destinatario_nombre   text not null,
  destinatario_telefono text not null,
  nota               text,

  metros_ruta        integer not null check (metros_ruta >= 0),
  tarifa             integer not null default 0,  -- la calcula la base (trigger)
  token_seguimiento  text not null unique default encode(gen_random_bytes(12), 'hex'),

  creado_en          timestamptz not null default now(),
  aceptado_en        timestamptz,
  recogido_en        timestamptz,
  entregado_en       timestamptz,
  cancelado_en       timestamptz
);
create index on pedidos (estado);
create index on pedidos (socio_id, entregado_en);

-- La tarifa siempre la calcula la base, nunca la app.
create or replace function fijar_tarifa() returns trigger language plpgsql as $$
begin
  new.tarifa := calcular_tarifa(new.metros_ruta);
  return new;
end $$;
create trigger pedidos_fijar_tarifa before insert on pedidos
  for each row execute function fijar_tarifa();

-- Código de cierre en tabla aparte: el socio NO puede leerlo, solo el negocio (que lo envía al cliente) y el admin.
create table codigos_cierre (
  pedido_id uuid primary key references pedidos(id) on delete cascade,
  codigo    text not null default lpad((floor(random() * 10000))::int::text, 4, '0')
);
create or replace function crear_codigo() returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into codigos_cierre (pedido_id) values (new.id);
  return new;
end $$;
create trigger pedidos_crear_codigo after insert on pedidos
  for each row execute function crear_codigo();

-- ============ Pagos (los paga el negocio, en línea) ============
create table pagos (
  id            uuid primary key default gen_random_uuid(),
  pedido_id     uuid not null references pedidos(id),
  pasarela      text not null,          -- 'wompi' o 'mercadopago'
  referencia    text not null unique,
  monto         integer not null,
  estado        estado_pago not null default 'pendiente',
  creado_en     timestamptz not null default now(),
  actualizado_en timestamptz not null default now()
);

-- ============ Rastreo en vivo ============
create table ubicaciones (
  id         bigserial primary key,
  socio_id   uuid not null references socios(id),
  pedido_id  uuid references pedidos(id),
  lat        double precision not null,
  lng        double precision not null,
  registrado_en timestamptz not null default now()
);
create index on ubicaciones (pedido_id, registrado_en desc);

-- ============ Acciones del socio ============
-- "Yo lo llevo": solo el primero que toca gana el pedido.
create or replace function aceptar_pedido(p_pedido uuid)
returns pedidos language plpgsql security definer set search_path = public as $$
declare r pedidos;
begin
  if not exists (select 1 from socios where id = auth.uid() and estado = 'aprobado') then
    raise exception 'Socio no aprobado';
  end if;
  if exists (select 1 from pedidos where socio_id = auth.uid() and estado in ('asignado','recogido')) then
    raise exception 'Ya tienes un pedido en curso';
  end if;
  update pedidos set socio_id = auth.uid(), estado = 'asignado', aceptado_en = now()
   where id = p_pedido and estado = 'buscando_socio'
     and exists (select 1 from pagos where pedido_id = p_pedido and estado = 'aprobado')
  returning * into r;
  if r.id is null then raise exception 'Otro socio ya lo tomó o no está pagado'; end if;
  return r;
end $$;

create or replace function marcar_recogido(p_pedido uuid)
returns void language plpgsql security definer set search_path = public as $$
begin
  update pedidos set estado = 'recogido', recogido_en = now()
   where id = p_pedido and socio_id = auth.uid() and estado = 'asignado';
  if not found then raise exception 'Pedido no válido'; end if;
end $$;

-- Cierre con el código que solo tiene el cliente final.
create or replace function cerrar_pedido(p_pedido uuid, p_codigo text)
returns void language plpgsql security definer set search_path = public as $$
begin
  update pedidos set estado = 'entregado', entregado_en = now()
   where id = p_pedido and socio_id = auth.uid() and estado = 'recogido'
     and exists (select 1 from codigos_cierre c where c.pedido_id = p_pedido and c.codigo = p_codigo);
  if not found then raise exception 'Código incorrecto'; end if;
end $$;

-- ============ Comisión escalonada diaria ============
-- Porcentaje del socio según pedidos entregados en el día (todo el día se paga al nivel alcanzado).
-- 1-9: 50 · 10-14: 55 · 15-19: 60 · 20-24: 65 · 25+: 70 (si Puntaje >= 80, si no se queda en 65).
create or replace function porcentaje_socio(pedidos_dia integer, puntaje numeric)
returns integer language sql immutable as $$
  select case
    when pedidos_dia >= 25 and puntaje >= 80 then 70
    when pedidos_dia >= 20 then 65
    when pedidos_dia >= 15 then 60
    when pedidos_dia >= 10 then 55
    else 50
  end;
$$;

-- Liquidación por socio y día (hora de Colombia).
create or replace view liquidacion_diaria with (security_invoker = true) as
with dia as (
  select p.socio_id,
         (p.entregado_en at time zone 'America/Bogota')::date as fecha,
         count(*)::int  as pedidos,
         sum(p.tarifa)::int as total_tarifas
    from pedidos p
   where p.estado = 'entregado'
   group by 1, 2
)
select d.socio_id, d.fecha, d.pedidos, d.total_tarifas,
       porcentaje_socio(d.pedidos, s.puntaje) as porcentaje_socio,
       round(d.total_tarifas * porcentaje_socio(d.pedidos, s.puntaje) / 100.0)::int as pago_socio,
       d.total_tarifas - round(d.total_tarifas * porcentaje_socio(d.pedidos, s.puntaje) / 100.0)::int as comision_domi,
       (d.pedidos >= 12 and s.puntaje >= 80) as dia_completado
  from dia d join socios s on s.id = d.socio_id;

-- ============ Seguimiento del cliente final (sin cuenta) ============
-- El enlace lleva el token; muestra estado, socio y última ubicación. El código de cierre va aparte por SMS/WhatsApp.
create or replace function seguimiento(p_token text)
returns table (estado estado_pedido, destino text, socio_nombre text,
               lat double precision, lng double precision, actualizado timestamptz)
language sql security definer set search_path = public stable as $$
  select p.estado, p.destino_direccion, pf.nombre, u.lat, u.lng, u.registrado_en
    from pedidos p
    left join perfiles pf on pf.id = p.socio_id
    left join lateral (select lat, lng, registrado_en from ubicaciones
                        where pedido_id = p.id order by registrado_en desc limit 1) u on true
   where p.token_seguimiento = p_token;
$$;
grant execute on function seguimiento(text) to anon;

-- ============ Seguridad (Row Level Security) ============
create or replace function es_admin() returns boolean language sql stable security definer set search_path = public as $$
  select exists (select 1 from perfiles where id = auth.uid() and rol = 'admin');
$$;

alter table perfiles    enable row level security;
alter table negocios    enable row level security;
alter table socios      enable row level security;
alter table pedidos     enable row level security;
alter table pagos       enable row level security;
alter table ubicaciones enable row level security;
alter table codigos_cierre enable row level security;

create policy codigo_ver on codigos_cierre for select using (
  es_admin() or exists (select 1 from pedidos where pedidos.id = codigos_cierre.pedido_id and negocio_id = auth.uid())
);

create policy perfil_propio on perfiles for all using (id = auth.uid() or es_admin()) with check (id = auth.uid() or es_admin());
create policy negocio_propio on negocios for all using (id = auth.uid() or es_admin()) with check (id = auth.uid() or es_admin());
create policy socio_lee_propio on socios for select using (id = auth.uid() or es_admin());
create policy socio_registro on socios for insert with check (id = auth.uid() and estado = 'pendiente');
create policy admin_socios on socios for update using (es_admin());

-- Negocio: crea y ve sus pedidos. Socio: ve los disponibles y los suyos. Admin: todo.
create policy pedidos_negocio_crea on pedidos for insert with check (negocio_id = auth.uid());
create policy pedidos_ver on pedidos for select using (
  negocio_id = auth.uid() or socio_id = auth.uid() or es_admin()
  or (estado = 'buscando_socio' and exists (select 1 from socios where id = auth.uid() and estado = 'aprobado'))
);
create policy pedidos_admin on pedidos for update using (es_admin());

create policy pagos_ver on pagos for select using (
  es_admin() or exists (select 1 from pedidos where pedidos.id = pagos.pedido_id and negocio_id = auth.uid())
);  -- los pagos los escribe solo el servidor (webhook de la pasarela con service_role)

create policy ubic_socio on ubicaciones for insert with check (socio_id = auth.uid());
create policy ubic_ver on ubicaciones for select using (
  socio_id = auth.uid() or es_admin()
  or exists (select 1 from pedidos where pedidos.id = ubicaciones.pedido_id and negocio_id = auth.uid())
);

-- Tiempo real para alertas y mapa en vivo
alter publication supabase_realtime add table pedidos, ubicaciones;

-- ============ Permisos de la API ============
-- Explícitos para que funcione aunque "Grant API access to new tables automatically" esté desmarcado.
-- Las políticas RLS de arriba siguen decidiendo qué filas ve cada quien.
grant usage on schema public to anon, authenticated;
grant select, insert, update on perfiles, negocios, socios, pedidos, ubicaciones to authenticated;
grant select on pagos, codigos_cierre, liquidacion_diaria to authenticated;
grant usage on sequence ubicaciones_id_seq to authenticated;
grant execute on function calcular_tarifa(integer), porcentaje_socio(integer, numeric), es_admin(),
  aceptar_pedido(uuid), marcar_recogido(uuid), cerrar_pedido(uuid, text) to authenticated;
grant execute on function seguimiento(text) to anon, authenticated;
