# Domi · código

- `supabase/migrations/0001_inicial.sql`: base de datos de la fase 1 (negocios, socios, pedidos, pagos, rastreo, liquidación diaria).

## Qué hace la base
- **Tarifa:** $3.000 + $0,80 por metro, redondeada hacia arriba a la centena. La calcula la base, no la app (nadie puede cambiar el precio).
- **"Yo lo llevo":** `aceptar_pedido` le da el pedido solo al primer socio aprobado que lo toque, si está pagado y el socio no tiene otro en curso.
- **Código de cierre:** 4 dígitos en una tabla que el socio no puede leer; solo el negocio (para enviarlo al cliente) y el admin. `cerrar_pedido` exige el código correcto.
- **Liquidación diaria:** vista `liquidacion_diaria` con la comisión escalonada (50/55/60/65/70 %, el 70 % exige Puntaje 80+) y si el día cuenta para racha (12+ pedidos, Puntaje 80+).
- **Seguimiento sin app:** `seguimiento(token)` devuelve estado y ubicación del socio para el enlace del cliente final.
- **Seguridad:** cada negocio ve solo sus pedidos; cada socio, los disponibles y los suyos; el admin, todo.

## Cómo usarlo
1. Crea un proyecto gratis en https://supabase.com.
2. Abre *SQL Editor*, pega el archivo `0001_inicial.sql` y ejecútalo.
