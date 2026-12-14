/*
# list_service_boxes sin límite de 1000 filas

## Problema
PostgREST (la API de Supabase) aplica un tope de 1000 filas por respuesta
(db.max_rows). La función list_service_boxes devuelve una fila por caja, por lo
que cuando un servicio tiene más de 1000 cajas la lista se trunca silenciosamente
y el usuario cree que las cajas restantes no están registradas.

## Cambios
- Se reescribe list_service_boxes para que devuelva TODAS las cajas empaquetadas
  en UNA sola fila de tipo jsonb (un arreglo de objetos). El tope de filas por
  respuesta no aplica porque la respuesta es una sola fila.
- Se conserva el mismo contenido por caja: numero_caja, placas, placas_reoperadas.
- Se conserva el filtro que excluye cajas completadas y el orden numérico.

## Seguridad
- SECURITY INVOKER se mantiene (las políticas RLS de placas siguen aplicando).
- EXECUTE se revoca de PUBLIC/anon y se concede solo a authenticated
  (soltar la función elimina los grants anteriores).
*/

DROP FUNCTION IF EXISTS public.list_service_boxes(uuid, text);

CREATE OR REPLACE FUNCTION public.list_service_boxes(p_produccion_id uuid, p_servicio text)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = public
AS $$
  SELECT COALESCE(
    jsonb_agg(
      jsonb_build_object(
        'numero_caja', sub.numero_caja,
        'placas', sub.placas,
        'placas_reoperadas', sub.placas_reoperadas
      )
      ORDER BY sub.orden, sub.numero_caja
    ),
    '[]'::jsonb
  )
  FROM (
    SELECT
      p.numero_caja,
      count(*)::bigint AS placas,
      count(*) FILTER (
        WHERE EXISTS (SELECT 1 FROM reoperaciones r WHERE r.placa_id = p.id)
      )::bigint AS placas_reoperadas,
      CASE WHEN p.numero_caja ~ '^[0-9]+$' THEN p.numero_caja::bigint END AS orden
    FROM placas p
    WHERE p.produccion_id = p_produccion_id
      AND p.servicio = p_servicio
      AND NOT EXISTS (
        SELECT 1 FROM box_completion bc
        WHERE bc.produccion_id = p.produccion_id
          AND bc.servicio = p.servicio
          AND bc.numero_caja = p.numero_caja
      )
    GROUP BY p.numero_caja
  ) sub;
$$;

REVOKE EXECUTE ON FUNCTION public.list_service_boxes(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_service_boxes(uuid, text) TO authenticated;