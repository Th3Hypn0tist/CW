-- Storage-only smoke. Fixture data rolls back.
BEGIN;
INSERT INTO cw.specification_artifacts VALUES
 (repeat('a',40),'{}'),(repeat('b',40),'{}'),(repeat('c',40),'{}');
INSERT INTO cw.specification_sets(reference,manifest)
VALUES ('fixture:1',jsonb_build_object(
 'ccf',jsonb_build_object('git_blob_sha',repeat('a',40)),
 'nodetypes',jsonb_build_object('git_blob_sha',repeat('b',40)),
 'rulesets',jsonb_build_object('git_blob_sha',repeat('c',40))));
DO $$
DECLARE
 doc jsonb := $model${
  "format": {
    "contract_format": "CANONICAL_CONTRACT",
    "format_version": "2.1"
  },
  "identity": {
    "id": "fixture",
    "name": "Fixture",
    "type": "canonical_wireframe",
    "version": "1"
  },
  "specification_ref": "fixture:1",
  "status": "unlocked",
  "purpose": "Storage fixture, not semantic validation",
  "scope": {
    "owns": [],
    "does_not_own": []
  },
  "constraints": {
    "invariants": []
  },
  "references": [],
  "gaps": [],
  "prose": {
    "summary": "",
    "notes": ""
  },
  "entities": [
    {
      "id": "#ABS:topic:a",
      "name": "A",
      "entity_type_ref": "abs",
      "status": "unlocked",
      "properties": [
        {
          "id": "summary",
          "property_type_ref": "data",
          "ruleset_ref": "RULESET_DATA",
          "status": "unlocked",
          "value": null
        },
        {
          "id": "link1",
          "property_type_ref": "link",
          "ruleset_ref": "RULESET_LINK",
          "status": "unlocked",
          "value": {
            "link_type_ref": "#ABS:Topology",
            "parent_ref": "#ABS:topic:a",
            "child_ref": "#ABS:topic:b",
            "properties": {
              "weight": 2
            }
          }
        },
        {
          "id": "link2",
          "property_type_ref": "link",
          "ruleset_ref": "RULESET_LINK",
          "status": "unlocked",
          "value": {
            "link_type_ref": "ABS:Topology:dependency",
            "parent_ref": "#ABS:topic:a",
            "child_ref": {
              "entity_ref": "#ABS:topic:b",
              "property_ref": "summary"
            },
            "properties": {}
          }
        }
      ]
    },
    {
      "id": "#ABS:topic:b",
      "name": "B",
      "entity_type_ref": "abs",
      "status": "unlocked",
      "properties": [
        {
          "id": "summary",
          "property_type_ref": "data",
          "ruleset_ref": "RULESET_DATA",
          "status": "unlocked",
          "value": {
            "text": "ää 😃",
            "list": [
              2,
              1
            ]
          }
        }
      ],
      "metadata": {
        "custom": true
      }
    },
    {
      "id": "#ABS:Topology",
      "name": "Topology",
      "entity_type_ref": "topology_entity",
      "status": "unlocked",
      "properties": []
    },
    {
      "id": "#ABS:custom",
      "name": "Custom",
      "entity_type_ref": "novel_node",
      "status": "unlocked",
      "properties": [
        {
          "id": "novel",
          "property_type_ref": "novel_property",
          "ruleset_ref": "NOVEL_RULESET",
          "status": "unlocked",
          "value": [
            1,
            2
          ]
        },
        {
          "id": "incomplete",
          "property_type_ref": "link",
          "ruleset_ref": "RULESET_LINK",
          "status": "unlocked",
          "value": {
            "link_type_ref": "incomplete"
          }
        }
      ],
      "extra_section": {
        "future": true
      }
    }
  ]
}$model$::jsonb;
 mid bigint;
 other bigint;
 invalid jsonb;
BEGIN
 mid:=cw.import_model(doc);
 IF cw.export_model(mid) IS DISTINCT FROM doc THEN RAISE EXCEPTION 'round-trip mismatch'; END IF;
 IF cw.import_model(doc) IS DISTINCT FROM mid THEN RAISE EXCEPTION 'resume mismatch'; END IF;
 IF (SELECT count(*) FROM cw.entities WHERE model_id=mid)<>4
 OR (SELECT count(*) FROM cw.properties p JOIN cw.entities e ON e.id=p.entity_id WHERE e.model_id=mid)<>6
 OR (SELECT count(*) FROM cw.topologies WHERE model_id=mid)<>2
 THEN RAISE EXCEPTION 'unexpected cardinality'; END IF;
 IF NOT EXISTS(SELECT 1 FROM cw.topology_navigation WHERE model_id=mid
 AND selector_mode='canonical_topology_ref' AND topology_entity_id IS NOT NULL
 AND parent_entity_candidate_id IS NOT NULL AND child_entity_candidate_id IS NOT NULL)
 THEN RAISE EXCEPTION 'topology lookup failed'; END IF;
 IF NOT EXISTS(SELECT 1 FROM cw.topology_navigation WHERE model_id=mid
 AND selector_mode='literal_relation' AND topology_entity_id IS NULL AND child_property_candidate_id IS NOT NULL)
 THEN RAISE EXCEPTION 'literal relation/property lookup failed'; END IF;
 other:=cw.import_model(jsonb_set(doc,'{identity,id}','"fixture2"'::jsonb));
 IF other=mid THEN RAISE EXCEPTION 'model namespace failed'; END IF;
 IF EXISTS(SELECT 1 FROM cw.topology_navigation n JOIN cw.entities e ON e.id=n.child_entity_candidate_id
 WHERE n.model_id=mid AND e.model_id<>mid) THEN RAISE EXCEPTION 'cross-model endpoint leak'; END IF;
 BEGIN
   PERFORM cw.import_model(jsonb_set(doc,'{purpose}','"changed"'::jsonb));
   RAISE EXCEPTION 'conflicting version accepted';
 EXCEPTION WHEN raise_exception THEN
   IF SQLERRM<>'Conflicting CW model version' THEN RAISE; END IF;
 END;
 invalid:=jsonb_set(doc,'{identity,version}','"2"'::jsonb);
 invalid:=jsonb_set(invalid,'{entities,0,properties}',
   (invalid#>'{entities,0,properties}') || jsonb_build_array(invalid#>'{entities,0,properties,0}'));
 BEGIN
   PERFORM cw.import_model(invalid);
   RAISE EXCEPTION 'duplicate property identity accepted';
 EXCEPTION WHEN unique_violation THEN NULL;
 END;
 IF EXISTS(SELECT 1 FROM cw.models WHERE canonical_id='fixture' AND canonical_version='2')
 THEN RAISE EXCEPTION 'failed import leaked model'; END IF;
END;
$$;
SET CONSTRAINTS ALL IMMEDIATE;
ROLLBACK;
SELECT 'CW persistence smoke: OK';
