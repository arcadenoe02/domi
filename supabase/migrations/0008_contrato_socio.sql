-- Domi · 0008: contrato del socio aceptado en la app (firma electrónica).
-- Ley 527 de 1999 y Decreto 2364 de 2012 (compilado en el Decreto 1074 de 2015):
-- la firma debe corresponder solo al firmante (cuenta con contraseña, que se vuelve a escribir)
-- y debe poder detectarse cualquier cambio posterior (texto, huella SHA-256 y registros que no se pueden modificar).
-- Se puede ejecutar más de una vez. Para publicar una versión nueva: migración nueva con insert de la versión 2.

create table if not exists contratos (
  version      integer primary key,
  titulo       text not null,
  texto        text not null,
  huella       text not null,            -- SHA-256 del texto
  publicado_en timestamptz not null default now()
);

create table if not exists contrato_aceptaciones (
  id          bigserial primary key,
  socio_id    uuid not null references socios(id),
  version     integer not null references contratos(version),
  huella      text not null,
  aceptado_en timestamptz not null default now(),
  ip          text,
  dispositivo text,
  unique (socio_id, version)
);

-- Nadie puede modificar ni borrar un contrato publicado ni una aceptación.
create or replace function bloquear_cambios() returns trigger language plpgsql as $$
begin
  raise exception 'Este registro no se puede modificar ni borrar';
end $$;
drop trigger if exists contratos_inmutables on contratos;
create trigger contratos_inmutables before update or delete on contratos
  for each row execute function bloquear_cambios();
drop trigger if exists aceptaciones_inmutables on contrato_aceptaciones;
create trigger aceptaciones_inmutables before update or delete on contrato_aceptaciones
  for each row execute function bloquear_cambios();

alter table contratos enable row level security;
alter table contrato_aceptaciones enable row level security;
revoke all on contratos, contrato_aceptaciones from anon, authenticated;
grant select on contratos, contrato_aceptaciones to authenticated;
drop policy if exists contratos_leer on contratos;
create policy contratos_leer on contratos for select to authenticated using (true);
drop policy if exists aceptaciones_leer on contrato_aceptaciones;
create policy aceptaciones_leer on contrato_aceptaciones for select to authenticated
  using (socio_id = auth.uid() or es_admin());

-- Versión 1 (borrador pendiente de abogado).
insert into contratos (version, titulo, texto, huella)
select 1, 'Contrato de socio domiciliario y comodato de patineta (borrador v1)', t,
       encode(sha256(convert_to(t, 'UTF8')), 'hex')
  from (select $contrato$# CONTRATO DE VINCULACIÓN DE SOCIO DOMICILIARIO INDEPENDIENTE Y COMODATO DE PATINETA ELÉCTRICA

**BORRADOR v1 — PENDIENTE DE REVISIÓN DE ABOGADO. No usar con socios reales hasta que un abogado lo apruebe.**

Entre **[RAZÓN SOCIAL DE DOMI — PENDIENTE]**, identificada con NIT **[PENDIENTE]**, con domicilio en San José del Guaviare (Guaviare), en adelante **DOMI**, y la persona que acepta este contrato desde su cuenta en la aplicación Domi, cuyos datos de identificación quedan registrados en la plataforma, en adelante **EL SOCIO**, se celebra el presente contrato, que se rige por las siguientes cláusulas:

## 1. Objeto

DOMI opera una plataforma digital que conecta a negocios y personas que necesitan enviar pedidos con socios domiciliarios que los transportan en patineta eléctrica. EL SOCIO se vincula como prestador independiente del servicio de domicilio a través de la plataforma, y DOMI le entrega en comodato una patineta eléctrica para ese fin.

## 2. Naturaleza de la relación

2.1. EL SOCIO presta el servicio con autonomía: decide si se conecta, cuándo y por cuánto tiempo, y qué pedidos acepta.

2.2. La relación se rige por las normas aplicables al trabajo en plataformas digitales de reparto, en particular la Ley 2466 de 2025 y sus decretos reglamentarios. **[PENDIENTE ABOGADO: confirmar la modalidad (independiente o dependiente) y su redacción según la Ley 2466 de 2025, artículo 27, y el Decreto 0991 de 2026.]**

2.3. Aportes a seguridad social: DOMI hará los aportes que la ley le asigne a la plataforma y retendrá del pago al SOCIO la parte que a este le corresponda, en los términos y fechas que fije la reglamentación vigente. **[PENDIENTE ABOGADO: porcentajes y fecha de exigibilidad.]**

## 3. Cómo funciona el servicio

3.1. DOMI publica en la aplicación los pedidos disponibles con su valor. EL SOCIO acepta un pedido tocando "Yo lo llevo".

3.2. Cada pedido se cierra con el código que solo tiene el cliente final. Sin el código, el pedido no se considera entregado.

3.3. Todos los pagos son en línea. EL SOCIO no debe recibir dinero en efectivo de clientes ni de negocios.

## 4. Tarifa y pago al socio

4.1. La tarifa de cada domicilio es de $3.000 más $0,80 por metro de recorrido, redondeada a la centena superior, o la que DOMI publique en la aplicación con anterioridad.

4.2. EL SOCIO recibe un porcentaje del valor de los domicilios entregados en el día, según la cantidad entregada ese día:

| Domicilios entregados en el día | Socio | DOMI |
|---|---|---|
| 1 a 9 | 50 % | 50 % |
| 10 a 14 | 55 % | 45 % |
| 15 a 19 | 60 % | 40 % |
| 20 a 24 | 65 % | 35 % |
| 25 o más (con Puntaje Domi de 80 o más) | 70 % | 30 % |

4.3. Al alcanzar un nuevo nivel, todos los domicilios de ese día se pagan con el porcentaje del nuevo nivel.

4.4. DOMI liquida diariamente y paga **[PENDIENTE: frecuencia de pago (diaria o semanal), medio de pago y fecha de corte]**, descontando la cuota de la patineta (cláusula 5) y las retenciones de ley.

4.5. Los incentivos (rachas, Socio Plus y puntos) se rigen por las condiciones publicadas en la aplicación y hacen parte de la comisión del SOCIO.

## 5. Comodato de la patineta eléctrica

5.1. DOMI entrega al SOCIO, a título de comodato, una patineta eléctrica con su kit, identificada en el acta de entrega (marca, serial y estado), que hace parte de este contrato.

5.2. El kit tiene un valor de **$2.300.000 [PENDIENTE CONFIRMAR]**. EL SOCIO paga una cuota de **$50.000 semanales durante 52 semanas [PENDIENTE CONFIRMAR]**, que se descuenta de sus pagos. **[PENDIENTE ABOGADO: si la patineta pasa a ser del SOCIO al terminar las cuotas, la figura es compraventa a plazos y no comodato; definir la figura correcta.]**

5.3. EL SOCIO se obliga a usar la patineta solo para el servicio y su uso personal razonable, a cuidarla, a no prestarla, venderla, empeñarla ni modificarla, y a informar de inmediato cualquier daño, robo o pérdida.

5.4. La patineta tiene un rastreador GPS con bloqueo remoto. EL SOCIO acepta que DOMI la ubique y la bloquee en caso de robo, de mora en las cuotas **[PENDIENTE: número de cuotas]** o de terminación del contrato.

5.5. Daños, robo o pérdida: **[PENDIENTE: quién paga, deducible, seguro de la patineta]**.

5.6. Al terminar el contrato antes de pagar todas las cuotas, EL SOCIO devuelve la patineta en buen estado, salvo el desgaste normal, en un plazo de **[PENDIENTE] días**. **[PENDIENTE: qué pasa con las cuotas ya pagadas.]**

## 6. Confianza y no desvío de clientes

6.1. EL SOCIO no ofrecerá ni prestará servicios de domicilio por fuera de la plataforma a negocios o clientes que conoció a través de DOMI, durante la vigencia del contrato y hasta **6 meses** después de su terminación.

6.2. Los teléfonos de clientes y negocios se muestran enmascarados. EL SOCIO no debe pedir ni guardar datos de contacto de clientes o negocios.

6.3. Incumplir esta cláusula es causa de terminación del contrato y del bloqueo de la patineta. **[PENDIENTE ABOGADO: si se pacta una cláusula penal y su valor.]**

## 7. Ubicación (GPS) y datos personales

7.1. Mientras EL SOCIO esté conectado o con un pedido en curso, la aplicación registra su ubicación para asignar pedidos, mostrar al cliente el recorrido y cerrar el pedido.

7.2. DOMI trata los datos personales del SOCIO (identificación, fotos, referencias, ubicación y actividad) según la Ley 1581 de 2012 y su política de tratamiento de datos, que EL SOCIO autorizó al registrarse. EL SOCIO puede conocer, actualizar, rectificar y pedir la supresión de sus datos en **[PENDIENTE: correo de contacto]**.

7.3. Los documentos de identidad y referencias solo los ve el equipo de administración de DOMI.

## 8. Calidad del servicio

8.1. Clientes, negocios y socios se califican entre sí. El Puntaje Domi (0 a 100) se calcula con las calificaciones, los tiempos de entrega y la amabilidad, y puede usarse para dar prioridad en las alertas de pedidos y para acceder a niveles e incentivos.

8.2. EL SOCIO se compromete a tratar con respeto a clientes y negocios, cuidar los pedidos, respetar las normas de tránsito y usar casco y elementos de protección.

## 9. Carné digital

DOMI entrega al SOCIO un carné digital que puede mostrar a clientes y negocios. El carné deja de ser válido si la cuenta del SOCIO se suspende o el contrato termina.

## 10. Duración y terminación

10.1. El contrato tiene duración indefinida **[PENDIENTE ABOGADO: o un plazo fijo]**.

10.2. Cualquiera de las partes puede terminarlo con aviso de **[PENDIENTE] días** desde la aplicación o por escrito.

10.3. DOMI puede suspender o terminar la cuenta de inmediato por: recibir efectivo, desviar clientes, mal uso o venta de la patineta, fraude, agresiones o falsedad en los documentos. **[PENDIENTE ABOGADO: procedimiento y derecho de defensa del SOCIO.]**

## 11. Cambios al contrato

DOMI puede actualizar este contrato. La nueva versión se mostrará en la aplicación y EL SOCIO deberá aceptarla para seguir recibiendo pedidos. Si no la acepta, puede terminar el contrato sin penalidad.

## 12. Aceptación electrónica

12.1. Las partes acuerdan que este contrato se acepta por medios electrónicos, conforme a la Ley 527 de 1999 y al Decreto 2364 de 2012 (compilado en el Decreto 1074 de 2015). La aceptación desde la cuenta personal del SOCIO, protegida con su contraseña y confirmada al volver a escribirla, constituye su firma electrónica.

12.2. EL SOCIO se obliga a mantener su contraseña en reserva y a avisar a DOMI de inmediato si cree que otra persona la conoce.

12.3. DOMI guarda, sin posibilidad de modificarlos, el texto exacto aceptado, su huella digital (SHA-256), la fecha y hora, la cuenta y el dispositivo desde el que se aceptó. EL SOCIO puede descargar su copia en cualquier momento desde la aplicación.

## 13. Ley y conflictos

Este contrato se rige por la ley colombiana. Las diferencias se intentarán resolver primero de forma directa **[PENDIENTE ABOGADO: conciliación y jurisdicción competente]**.
$contrato$::text as t) x
on conflict (version) do nothing;

-- Versión vigente que el socio aún no ha aceptado (null si está al día).
create or replace function contrato_pendiente()
returns integer language sql security definer set search_path = public stable as $$
  select c.version from contratos c
   where c.version = (select max(version) from contratos)
     and exists (select 1 from socios where id = auth.uid())
     and not exists (select 1 from contrato_aceptaciones a
                      where a.socio_id = auth.uid() and a.version = c.version);
$$;
revoke execute on function contrato_pendiente() from public, anon;
grant execute on function contrato_pendiente() to authenticated;

create or replace function aceptar_contrato(p_version integer, p_dispositivo text)
returns timestamptz language plpgsql security definer set search_path = public as $$
declare c contratos; v_hora timestamptz;
begin
  if not exists (select 1 from socios where id = auth.uid()) then
    raise exception 'Solo los socios aceptan este contrato';
  end if;
  select * into c from contratos where version = p_version;
  if c.version is null or c.version <> (select max(version) from contratos) then
    raise exception 'Esta versión del contrato ya no está vigente';
  end if;
  insert into contrato_aceptaciones (socio_id, version, huella, ip, dispositivo)
  values (auth.uid(), c.version, c.huella,
          split_part(coalesce(current_setting('request.headers', true)::json->>'x-forwarded-for', ''), ',', 1),
          left(p_dispositivo, 300))
  on conflict (socio_id, version) do nothing;
  select aceptado_en into v_hora from contrato_aceptaciones
   where socio_id = auth.uid() and version = c.version;
  return v_hora;
end $$;
revoke execute on function aceptar_contrato(integer, text) from public, anon;
grant execute on function aceptar_contrato(integer, text) to authenticated;

-- Aprobar un socio exige además haber aceptado la versión vigente del contrato.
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
    if not exists (select 1 from contrato_aceptaciones
                    where socio_id = p_socio and version = (select max(version) from contratos)) then
      raise exception 'El socio no ha aceptado el contrato vigente';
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
