-- Master data for manual inbound grouping acceptance; source authorizations remain business commands.

INSERT INTO procurement_supplier (supplier_name, created_by, updated_by)
SELECT sample.supplier_name, @demo_actor_id, @demo_actor_id
FROM (
  SELECT '演示共批供应商甲' supplier_name UNION ALL
  SELECT '演示共批供应商乙'
) sample
WHERE NOT EXISTS (
  SELECT 1 FROM procurement_supplier s WHERE s.supplier_name = sample.supplier_name
);
