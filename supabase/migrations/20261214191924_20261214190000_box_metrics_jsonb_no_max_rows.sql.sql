/*
# get_box_metrics sin límite de 1000 filas + excluir solo cajas cerradas en list_service_boxes

## Problema
PostgREST aplica un tope de 1000 filas por respuesta (db.max_rows).
get_box_metrics devuelve una fila por caja, así que el panel "Cerrar cajas"
del Lector QR se truncaba en 1000 cajas cuando el servicio tiene más.

## Cambios
1. get_box_metrics ahora devuelve TODAS las cajas empaquetadas en UNA sola fila
   jsonb (arreglo de objetos). Mismas columnas por caja, mismo orden.
2. list_service_boxes (jsonb desde la migración anterior): se corrige la
   exclusión para respetar reaperturas — solo se excluyen cajas con
   completada_manual = true, igual que en el concepto más reciente.

## Seguridad
- get_box_metrics conserva SECURITY INVOKER (RLS de service_boxes aplica).
- list_service_boxes conserva SECURITY INVOKER.
- EXECUTE se revoca de PUBLIC/anon y se concede solo a authenticated.
*/

DROP FUNCTION IF EXISTS public.get_box_metrics(uuid);

CREATE OR REPLACE FUNCTION public.get_box_metrics(p_produccion_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY INVOKER
SET search_path = ''
AS $$
WITH box_reops AS (
  SELECT p.servicio, p.numero_caja,
    count(r.id) AS reops,
    count(r.id) FILTER (WHERE r.estado = 'pendiente') AS pend,
    count(DISTINCT r.placa_id) AS placas_afectadas,
    count(DISTINCT r.placa_id) FILTER (WHERE r.estado = 'pendiente') AS placas_con_pendientes
  FROM public.placas p
  JOIN public.reoperaciones r ON r.produccion_id = p.produccion_id AND r.placa_id = p.id
  WHERE p.produccion_id = p_produccion_id
  GROUP BY p.servicio, p.numero_caja
),
box_recups AS (
  SELECT p.servicio, p.numero_caja, count(c.id) AS recups
  FROM public.placas p
  JOIN public.recuperaciones c ON c.produccion_id = p.produccion_id AND c.placa_id = p.id
  WHERE p.produccion_id = p_produccion_id
  GROUP BY p.servicio, p.numero_caja
),
rows_agg AS (
  SELECT jsonb_agg(
    jsonb_build_object(
      'key', sb.servicio || '|' || sb.numero_caja,
      'servicio', sb.servicio,
      'numero_caja', sb.numero_caja,
      'placas', COALESCE(sb.cantidad_placas, 0),
      'placas_afectadas', COALESCE(br.placas_afectadas, 0),
      'placas_con_pendientes', COALESCE(br.placas_con_pendientes, 0),
      'reoperaciones', COALESCE(br.reops, 0),
      'pendientes', COALESCE(br.pend, 0),
      'recuperaciones', COALESCE(bcr.recups, 0),
      'estado',
        CASE
          WHEN COALESCE(br.pend, 0) > 0 THEN 'con_reoperaciones'
          WHEN COALESCE(bc.completada_manual, false) AND COALESCE(br.reops, 0) > 0 THEN 'completada_ro'
          WHEN COALESCE(bc.completada_manual, false) THEN 'completada'
          ELSE 'en_proceso'
        END,
      'completada_manual', COALESCE(bc.completada_manual, false),
      'completada_at', bc.completada_at,
      'placas_no_completadas', COALESCE(bc.placas_no_completadas, 0)
    )
    ORDER BY sb.servicio,
      CASE WHEN sb.numero_caja ~ '^[0-9]+$' THEN sb.numero_caja::bigint ELSE NULL END,
      sb.numero_caja
  ) AS data
  FROM public.service_boxes sb
  LEFT JOIN box_reops br ON br.servicio = sb.servicio AND br.numero_caja = sb.numero_caja
  LEFT JOIN box_recups bcr ON bcr.servicio = sb.servicio AND bcr.numero_caja = sb.numero_caja
  LEFT JOIN public.box_completion bc ON bc.produccion_id = sb.produccion_id
    AND bc.servicio = sb.servicio AND bc.numero_caja = sb.numero_caja
  WHERE sb.produccion_id = p_produccion_id
)
SELECT COALESCE((SELECT data FROM rows_agg), '[]'::jsonb);
$$;

GRANT EXECUTE ON FUNCTION public.get_box_metrics(uuid) TO authenticated;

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
          AND bc.completada_manual = true
      )
    GROUP BY p.numero_caja
  ) sub;
$$;

REVOKE EXECUTE ON FUNCTION public.list_service_boxes(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.list_service_boxes(uuid, text) TO authenticated;